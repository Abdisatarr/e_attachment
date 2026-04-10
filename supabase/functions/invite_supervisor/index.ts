import { serve } from "https://deno.land/std/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

serve(async (req) => {
  try {
    const { full_name, email, school_id, department_id, program_id } = await req.json();

    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
    );

    // 1️⃣ Create auth user
    const { data: authUser, error: authError } = await supabase.auth.admin.createUser({
      email,
      email_confirm: true,
    });

    if (authError) throw authError;

    const authId = authUser.user.id;

    // 2️⃣ Insert profile with SAME ID
    const { error: profileError } = await supabase
      .from("profiles")
      .insert({
        id: authId,
        full_name,
        email,
        role: "supervisor",
        status: "pending",
        school_id,
        department_id,
        program_id,
      });

    if (profileError) throw profileError;

    // 3️⃣ Generate token
    const token = crypto.randomUUID();
    const expires_at = new Date(Date.now() + 1000 * 60 * 60 * 24).toISOString();

    // 4️⃣ Save invitation
    const { error: inviteError } = await supabase
      .from("supervisor_invitations")
      .insert({
        supervisor_id: authId,
        email,
        token,
        expires_at,
        used: false,
      });

    if (inviteError) throw inviteError;

    // ⭐ 5️⃣ Send email (added part — safe, non‑blocking)
    try {
      await fetch("https://api.resend.com/emails", {
        method: "POST",
        headers: {
          "Authorization": `Bearer ${Deno.env.get("RESEND_API_KEY")}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({
          from: "E-Attachment <no-reply@yourdomain.com>",
          to: email,
          subject: "Supervisor Invitation",
          html: `
            <p>Hello ${full_name},</p>
            <p>You have been invited as a supervisor.</p>
            <p><a href="https://your-app.com/activate?token=${token}">Activate your account</a></p>
            <p>This link expires in 24 hours.</p>
          `,
        }),
      });
    } catch (emailError) {
      console.log("Email sending failed:", emailError);
      // Do NOT throw — email failure must NOT break the app
    }

    return new Response(JSON.stringify({ success: true }), {
      status: 200,
      headers: { "Content-Type": "application/json" },
    });

  } catch (err: any) {
    return new Response(JSON.stringify({ error: err.message }), {
      status: 400,
      headers: { "Content-Type": "application/json" },
    });
  }
});
