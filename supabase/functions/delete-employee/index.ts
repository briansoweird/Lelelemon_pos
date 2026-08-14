// Deletes a staff account: removes the public.employees profile plus its
// matching auth.users record. Must run with the service role key because
// deleting auth users requires the admin API, which the Flutter client can
// never hold directly.
//
// Deploy: supabase functions deploy delete-employee
// Invoke: POST { employee_id }
// Auth: caller must be a signed-in admin employee (checked below).

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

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
    return jsonResponse({ error: "Only admins can delete employees" }, 403);
  }

  let payload: { employee_id?: string };
  try {
    payload = await req.json();
  } catch {
    return jsonResponse({ error: "Invalid JSON body" }, 400);
  }

  const { employee_id } = payload;
  if (!employee_id) {
    return jsonResponse({ error: "employee_id is required" }, 400);
  }

  if (employee_id === callerData.user.id) {
    return jsonResponse({ error: "You cannot delete your own account" }, 400);
  }

  const { data: target, error: targetError } = await admin
    .from("employees")
    .select("id, full_name")
    .eq("id", employee_id)
    .maybeSingle();

  if (targetError) {
    return jsonResponse({ error: targetError.message }, 400);
  }
  if (!target) {
    return jsonResponse({ error: "Employee not found" }, 404);
  }

  // orders.employee_id is a required, non-cascading foreign key to
  // employees, so deleting someone who has rung up sales would either fail
  // outright or (if the constraint were ever loosened) silently orphan
  // order history. Block it with a clear message and point admins at the
  // existing deactivate toggle, which is the safe way to revoke access
  // for staff who have processed orders.
  const { count: orderCount, error: orderCountError } = await admin
    .from("orders")
    .select("id", { count: "exact", head: true })
    .eq("employee_id", employee_id);

  if (orderCountError) {
    return jsonResponse({ error: orderCountError.message }, 400);
  }
  if (orderCount && orderCount > 0) {
    return jsonResponse(
      {
        error:
          `${target.full_name} has ${orderCount} order(s) on record and can't be deleted, ` +
          "since that would break sales history. Toggle their status to inactive instead " +
          "to revoke access while keeping their records intact.",
      },
      409,
    );
  }

  // Delete the profile row first, then the auth user. If the auth delete
  // fails, the orphaned auth user has no employee profile, so it simply
  // can't sign in as staff anymore.
  const { error: deleteEmployeeError } = await admin
    .from("employees")
    .delete()
    .eq("id", employee_id);

  if (deleteEmployeeError) {
    return jsonResponse({ error: deleteEmployeeError.message }, 400);
  }

  const { error: deleteAuthError } = await admin.auth.admin.deleteUser(employee_id);
  if (deleteAuthError) {
    return jsonResponse({ error: deleteAuthError.message }, 400);
  }

  return jsonResponse({ success: true }, 200);
});
