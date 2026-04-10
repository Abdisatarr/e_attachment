import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });

  try {
    const { token, password } = await req.json();

    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
    );

    // 1. Find invitation
    const { data: invite, error: inviteError } = await supabase
      .from("supervisor_invitations")
      .select("supervisor_id, expires_at, used, email")
      .eq("token", token)
      .maybeSingle();

    if (inviteError || !invite) {
      return new Response(JSON.stringify({ error: "Invalid token" }), {
        status: 400,
        headers: corsHeaders,
      });
    }

    if (invite.used) {
      return new Response(JSON.stringify({ error: "Token already used" }), {
        status: 400,
        headers: corsHeaders,
      });
    }

    if (new Date(invite.expires_at) < new Date()) {
      return new Response(JSON.stringify({ error: "Token expired" }), {
        status: 400,
        headers: corsHeaders,
      });
    }

    // 2. Set password for auth user
    const { data: updatedUser, error: updateError } =
      await supabase.auth.admin.updateUser(invite.supervisor_id, {
        password,
      });

    if (updateError) {
      return new Response(JSON.stringify({ error: updateError.message }), {
        status: 400,
        headers: corsHeaders,
      });
    }

    // 3. Activate profile
    await supabase
      .from("profiles")
      .update({
        status: "active",
        auth_id: invite.supervisor_id,
      })
      .eq("id", invite.supervisor_id);

    // 4. Mark invitation as used
    await supabase
      .from("supervisor_invitations")
      .update({ used: true, used_at: new Date().toISOString() })
      .eq("token", token);

    return new Response(JSON.stringify({ success: true }), {
      status: 200,
      headers: corsHeaders,
    });
  } catch (e) {
    return new Response(JSON.stringify({ error: e.message }), {
      status: 500,
      headers: corsHeaders,
    });
  }
});
