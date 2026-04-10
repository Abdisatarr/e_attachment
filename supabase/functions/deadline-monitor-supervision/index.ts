import { createClient } from "jsr:@supabase/supabase-js@2";

const client = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
);

Deno.serve(async () => {
  const now = new Date();

  // Get all semesters
  const { data: semesters, error } = await client
    .from("semesters")
    .select("*");

  if (error) {
    return new Response(error.message, { status: 500 });
  }

  // Loop through semesters and lock supervision if deadline passed
  for (const sem of semesters ?? []) {
    if (new Date(sem.supervision_deadline) < now) {
      await client
        .from("attachments")
        .update({ supervision_locked: true })
        .eq("semester_id", sem.id);
    }
  }

  return new Response(
    JSON.stringify({ status: "Supervision deadlines checked" }),
    { headers: { "Content-Type": "application/json" } }
  );
});
