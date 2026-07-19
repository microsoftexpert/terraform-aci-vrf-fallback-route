output "id" {
  description = <<-EOT
    Distinguished Name (DN) of the fallback route group —
    uni/tn-{tenant}/ctx-{vrf}/fbrg-{name}. This is the primary cross-module
    reference: pass it as `target_dn` to a hand-authored
    aci_relation_to_vrf_fallback_route_group, or consume it directly when wiring
    an L3Out module's own binding to this fallback route group.
  EOT
  value       = aci_vrf_fallback_route_group.this.id
}

output "name" {
  description = "The fallback route group name (fvFBRGroup.name)."
  value       = aci_vrf_fallback_route_group.this.name
}

output "fallback_route_dns" {
  description = "Map of fallback_routes key => fallback route DN (fvFBRoute) for every managed fallback route."
  value       = { for k, r in aci_vrf_fallback_route.this : k => r.id }
}

output "fallback_route_group_member_dns" {
  description = "Map of fallback_route_group_members key => member DN (fvFBRMember) for every managed next-hop member."
  value       = { for k, m in aci_vrf_fallback_route_group_member.this : k => m.id }
}

output "l3_outside_binding_dns" {
  description = "Map of l3_outside_bindings key => relation DN (l3extRsOutToFBRGroup) for every managed L3Out binding."
  value       = { for k, b in aci_relation_to_vrf_fallback_route_group.this : k => b.id }
}
