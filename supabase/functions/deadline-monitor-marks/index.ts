import { createClient } from "jsr:@supabase/supabase-js@2";

const client = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
);

Deno.serve(async () => {
  const now = new Date();

  // Fetch all semesters
  const { data: semesters, error } = await client
    .from("semesters")
    .select("*");

  if (error) {
    return new Response(error.message, { status: 500 });
  }

  // Loop through semesters and lock marks if deadline passed
  for (const sem of semesters ?? []) {
    if (new Date(sem.marks_deadline) < now) {
      await client
        .from("attachments")
        .update({ marks_locked: true })
        .eq("semester_id", sem.id);
    }
  }

  return new Response(
    JSON.stringify({ status: "Marks deadlines checked" }),
    { headers: { "Content-Type": "application/json" } }
  );
});
