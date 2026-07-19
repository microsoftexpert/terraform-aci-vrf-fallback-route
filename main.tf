# ── Keystone: the VRF fallback route group ─────────────────────────────────────
# The fallback route group (fvFBRGroup) is the container for static fallback next
# hops and prefixes; its id is the Distinguished Name
# uni/tn-{tenant}/ctx-{vrf}/fbrg-{name}. `name` is immutable — a change forces a
# new fallback route group. The parent VRF is referenced through parent_dn (the
# only parent attribute this resource exposes; there is no deprecated tenant_dn
# alternative here).
#
# The live provider schema also exposes vrf_fallback_route (a single nested
# attribute) and vrf_fallback_route_group_members (a nested set) directly on this
# resource. This module deliberately leaves both unset on the keystone and
# manages fallback routes and members instead through the dedicated
# aci_vrf_fallback_route / aci_vrf_fallback_route_group_member child resources
# below — that supports more than the one route the inline nested attribute
# allows, keeps addressing stable via for_each, and avoids two resources fighting
# over the same underlying managed objects.
resource "aci_vrf_fallback_route_group" "this" {
  parent_dn = var.vrf_dn
  name      = var.vrf_fallback_route_group.name

  annotation  = var.vrf_fallback_route_group.annotation
  name_alias  = var.vrf_fallback_route_group.name_alias
  description = var.vrf_fallback_route_group.description

  # ACI metadata lists (tagAnnotation / tagTag). Accepted as {key = value} maps for
  # ergonomics and converted to the provider's {key, value} object shape. Left
  # unmanaged (null) when empty so the module never fights provider-computed state.
  annotations = length(var.vrf_fallback_route_group.annotations) > 0 ? [
    for k, v in var.vrf_fallback_route_group.annotations : { key = k, value = v }
  ] : null
  tags = length(var.vrf_fallback_route_group.tags) > 0 ? [
    for k, v in var.vrf_fallback_route_group.tags : { key = k, value = v }
  ] : null
}

# ── Children: fallback routes ───────────────────────────────────────────────────
# One aci_vrf_fallback_route (fvFBRoute) per entry, iterated with for_each over a
# keyed map so inserts/removals never churn the whole set and addressing is
# stable. Each route is created under the fallback route group via
# parent_dn = the group's DN.
resource "aci_vrf_fallback_route" "this" {
  for_each = var.fallback_routes

  parent_dn      = aci_vrf_fallback_route_group.this.id
  prefix_address = each.value.prefix_address

  name        = each.value.name
  name_alias  = each.value.name_alias
  description = each.value.description
  annotation  = each.value.annotation

  annotations = length(each.value.annotations) > 0 ? [
    for k, v in each.value.annotations : { key = k, value = v }
  ] : null
  tags = length(each.value.tags) > 0 ? [
    for k, v in each.value.tags : { key = k, value = v }
  ] : null
}

# ── Children: fallback route group members (next hops) ─────────────────────────
# One aci_vrf_fallback_route_group_member (fvFBRMember) per entry, iterated with
# for_each over a keyed map. Each member is created under the fallback route
# group via parent_dn = the group's DN.
resource "aci_vrf_fallback_route_group_member" "this" {
  for_each = var.fallback_route_group_members

  parent_dn       = aci_vrf_fallback_route_group.this.id
  fallback_member = each.value.fallback_member

  name        = each.value.name
  name_alias  = each.value.name_alias
  description = each.value.description
  annotation  = each.value.annotation

  annotations = length(each.value.annotations) > 0 ? [
    for k, v in each.value.annotations : { key = k, value = v }
  ] : null
  tags = length(each.value.tags) > 0 ? [
    for k, v in each.value.tags : { key = k, value = v }
  ] : null
}

# ── Children: L3Out bindings (from the other side) ──────────────────────────────
# aci_relation_to_vrf_fallback_route_group (l3extRsOutToFBRGroup) is created under
# the referenced L3Out (parent_dn = the L3Out's DN) and points target_dn back at
# this fallback route group. Modeled here, rather than in the L3Out module, as a
# for_each over the keystone's consumers so the fallback route group's full set of
# bindings is authored and reviewed alongside it.
resource "aci_relation_to_vrf_fallback_route_group" "this" {
  for_each = var.l3_outside_bindings

  parent_dn = each.value.l3_outside_dn
  target_dn = aci_vrf_fallback_route_group.this.id

  annotation = each.value.annotation

  annotations = length(each.value.annotations) > 0 ? [
    for k, v in each.value.annotations : { key = k, value = v }
  ] : null
  tags = length(each.value.tags) > 0 ? [
    for k, v in each.value.tags : { key = k, value = v }
  ] : null
}
