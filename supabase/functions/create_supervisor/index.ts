import { serve } from "https://deno.land/std/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

serve(async (req) => {
  try {
    const { fullName, email, schoolId, departmentId, programId } = await req.json();

    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")! // admin key
    );

    // 1️⃣ Create auth user
    const { data: authUser, error: authError } = await supabase.auth.admin.createUser({
      email,
      email_confirm: true,
    });

    if (authError) throw authError;

    const authId = authUser.user.id;

    // 2️⃣ Insert profile
    const { error: profileError } = await supabase.from("profiles").insert({
      id: authId,
      full_name: fullName,
      email,
      role: "supervisor",
      status: "pending",
      school_id: schoolId,
      department_id: departmentId,
      program_id: programId,
    });

    if (profileError) throw profileError;

    return new Response(JSON.stringify({ success: true, authId }), {
      headers: { "Content-Type": "application/json" },
    });

  } catch (err) {
    return new Response(JSON.stringify({ error: err.message }), {
      status: 400,
      headers: { "Content-Type": "application/json" },
    });
  }
});
