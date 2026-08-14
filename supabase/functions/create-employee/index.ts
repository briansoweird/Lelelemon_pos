// Creates a new staff account: an auth.users record plus its matching
// public.employees profile. Must run with the service role key because
// creating auth users requires the admin API, which the Flutter client
// can never hold directly.
//
// Deploy: supabase functions deploy create-employee
// Invoke: POST { full_name, email, password, role, phone? }
// Auth: caller must be a signed-in admin employee (checked below).

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

const ALLOWED_ROLES = new Set(["admin", "cashier"]);

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

function jsonResponse(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (req.method !== "POST") {
    return jsonResponse({ error: "Method not allowed" }, 405);
  }

  const authHeader = req.headers.get("Authorization");
  if (!authHeader) {
    return jsonResponse({ error: "Missing Authorization header" }, 401);
  }

  const admin = createClient(SUPABASE_URL, SERVICE_ROLE_KEY);

  // Identify the caller from their JWT and confirm they're an admin.
  const { data: callerData, error: callerError } = await admin.auth.getUser(
    authHeader.replace("Bearer ", ""),
  );
  if (callerError || !callerData.user) {
    return jsonResponse({ error: "Invalid or expired session" }, 401);
  }

  const { data: callerEmployee, error: callerEmployeeError } = await admin
    .from("employees")
    .select("role")
    .eq("id", callerData.user.id)
    .single();

  if (callerEmployeeError || callerEmployee?.role !== "admin") {
    return jsonResponse({ error: "Only admins can create employees" }, 403);
  }

  let payload: {
    full_name?: string;
    email?: string;
    password?: string;
    role?: string;
    phone?: string;
  };
  try {
    payload = await req.json();
  } catch {
    return jsonResponse({ error: "Invalid JSON body" }, 400);
  }

  const { full_name, email, password, role, phone } = payload;

  if (!full_name || !email || !password || !role) {
    return jsonResponse(
      { error: "full_name, email, password, and role are required" },
      400,
    );
  }
  if (!ALLOWED_ROLES.has(role)) {
    return jsonResponse({ error: `role must be one of ${[...ALLOWED_ROLES].join(", ")}` }, 400);
  }
  if (password.length < 8) {
    return jsonResponse({ error: "password must be at least 8 characters" }, 400);
  }

  const { data: created, error: createError } = await admin.auth.admin.createUser({
    email,
    password,
    email_confirm: true,
  });

  if (createError || !created.user) {
    return jsonResponse({ error: createError?.message ?? "Failed to create user" }, 400);
  }

  const { data: employee, error: employeeError } = await admin
    .from("employees")
    .insert({
      id: created.user.id,
      full_name,
      email,
      role,
      phone: phone ?? null,
    })
    .select()
    .single();

  if (employeeError) {
    // Roll back the orphaned auth user so retries don't collide on email.
    await admin.auth.admin.deleteUser(created.user.id);
    return jsonResponse({ error: employeeError.message }, 400);
  }

  return jsonResponse({ employee }, 201);
});
