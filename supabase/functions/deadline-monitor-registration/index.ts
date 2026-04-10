import { createClient } from "jsr:@supabase/supabase-js@2";

const client = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
);

Deno.serve(async (req) => {
    const now = new Date();

    const { data: semesters, error } = await client
        .from("semesters")
        .select("*")
        .eq("registration_open", true);

    if (error) {
        return new Response(error.message, { status: 500 });
    }

    for (const sem of semesters ?? []) {
        if (new Date(sem.end_date) < now) {
            await client
                .from("semesters")
                .update({ registration_open: false })
                .eq("id", sem.id);
        }
    }

    return new Response(
        JSON.stringify({ status: "Registration deadlines checked" }),
        { headers: { "Content-Type": "application/json" } }
    );
});
