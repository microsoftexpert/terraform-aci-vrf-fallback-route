variable "vrf_dn" {
  type        = string
  description = <<-EOT
    Distinguished Name (DN) of the parent VRF this fallback route group is created
    under (e.g. module.vrf.id, DN format uni/tn-{name}/ctx-{name}). Wired to the
    fallback route group's parent_dn. Required — a VRF fallback route group cannot
    exist outside a VRF.
  EOT

  validation {
    condition     = can(regex("^uni/tn-[^/]+/ctx-[^/]+$", var.vrf_dn))
    error_message = "vrf_dn must be a VRF DN of the form uni/tn-{tenant}/ctx-{vrf}."
  }
}

variable "vrf_fallback_route_group" {
  description = <<-EOT
    The VRF fallback route group to manage (resource aci_vrf_fallback_route_group,
    class fvFBRGroup, DN uni/tn-{name}/ctx-{name}/fbrg-{name}).

    A fallback route group is a named container of static fallback next hops and
    prefixes that a VRF falls back to when its normal routing table has no match —
    used, for example, to steer otherwise-unroutable traffic to a firewall or
    default gateway of last resort. The minimal call (only `name`) produces the
    safe object: the Terraform orchestrator annotation is preserved and no routes
    or members are created until the `fallback_routes` /
    `fallback_route_group_members` maps are populated.

    object({
      name        = string                                     # REQUIRED. Fallback route group name; immutable — a change forces replacement. 1-64 chars.
      annotation  = optional(string, "orchestrator:terraform")  # ACI annotation marker; preserved so Terraform-managed objects are identifiable in APIC.
      name_alias  = optional(string, null)                      # Display alias shown in the APIC GUI.
      description = optional(string, null)                      # Free-form description.
      annotations = optional(map(string), {})                   # ACI tagAnnotation {key,value} pairs, given as a {key = value} map. Empty manages none.
      tags        = optional(map(string), {})                   # ACI tagTag {key,value} pairs, given as a {key = value} map. Empty manages none.
    })
  EOT

  type = object({
    name        = string
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
    annotations = optional(map(string), {})
    tags        = optional(map(string), {})
  })

  validation {
    condition     = length(var.vrf_fallback_route_group.name) >= 1 && length(var.vrf_fallback_route_group.name) <= 64
    error_message = "vrf_fallback_route_group.name must be 1-64 characters (the ACI managed-object name limit)."
  }

  validation {
    condition     = can(regex("^[a-zA-Z0-9_.:-]+$", var.vrf_fallback_route_group.name))
    error_message = "vrf_fallback_route_group.name may contain only letters, digits, and the characters _ . : - (ACI naming rules; no spaces)."
  }
}

variable "fallback_routes" {
  description = <<-EOT
    Fallback routes under this fallback route group (resource
    aci_vrf_fallback_route, class fvFBRoute, DN
    uni/tn-{name}/ctx-{name}/fbrg-{name}/pfx-[{prefix}]), as a map keyed by a
    stable natural key — the prefix address itself. Empty (the default) creates
    no fallback routes.

    map(object({
      prefix_address = string                                    # REQUIRED. The fallback prefix, e.g. "192.0.2.0/24".
      name            = optional(string, null)                    # Object name (distinct from the prefix key).
      name_alias      = optional(string, null)                    # Display alias shown in the APIC GUI.
      description     = optional(string, null)                    # Free-form description.
      annotation      = optional(string, "orchestrator:terraform") # ACI annotation marker.
      annotations     = optional(map(string), {})                  # tagAnnotation {key,value} pairs as a {key = value} map.
      tags            = optional(map(string), {})                  # tagTag {key,value} pairs as a {key = value} map.
    }))
  EOT

  type = map(object({
    prefix_address = string
    name           = optional(string, null)
    name_alias     = optional(string, null)
    description    = optional(string, null)
    annotation     = optional(string, "orchestrator:terraform")
    annotations    = optional(map(string), {})
    tags           = optional(map(string), {})
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, r in var.fallback_routes : can(regex("^[0-9a-fA-F:.]+/[0-9]{1,3}$", r.prefix_address))
    ])
    error_message = "Every fallback_routes[*].prefix_address must be an IPv4 or IPv6 prefix in CIDR form, e.g. 192.0.2.0/24."
  }

  validation {
    condition = alltrue([
      for k, r in var.fallback_routes : r.name == null || can(regex("^[a-zA-Z0-9_.:-]{1,64}$", r.name))
    ])
    error_message = "Every fallback_routes[*].name, when set, must be 1-64 characters matching ^[a-zA-Z0-9_.:-]+$ (ACI naming rules)."
  }
}

variable "fallback_route_group_members" {
  description = <<-EOT
    Fallback next-hop members under this fallback route group (resource
    aci_vrf_fallback_route_group_member, class fvFBRMember, DN
    uni/tn-{name}/ctx-{name}/fbrg-{name}/nexthop-[{address}]), as a map keyed by a
    stable natural key — the next-hop address itself. Empty (the default) creates
    no members.

    map(object({
      fallback_member = string                                    # REQUIRED. Next-hop address, e.g. "192.0.2.1".
      name            = optional(string, null)                     # Object name (distinct from the next-hop key).
      name_alias      = optional(string, null)                     # Display alias shown in the APIC GUI.
      description     = optional(string, null)                     # Free-form description.
      annotation      = optional(string, "orchestrator:terraform")  # ACI annotation marker.
      annotations     = optional(map(string), {})                   # tagAnnotation {key,value} pairs as a {key = value} map.
      tags            = optional(map(string), {})                   # tagTag {key,value} pairs as a {key = value} map.
    }))
  EOT

  type = map(object({
    fallback_member = string
    name            = optional(string, null)
    name_alias      = optional(string, null)
    description     = optional(string, null)
    annotation      = optional(string, "orchestrator:terraform")
    annotations     = optional(map(string), {})
    tags            = optional(map(string), {})
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, m in var.fallback_route_group_members : can(regex("^[0-9a-fA-F:.]+$", m.fallback_member))
    ])
    error_message = "Every fallback_route_group_members[*].fallback_member must be an IPv4 or IPv6 address, e.g. 192.0.2.1."
  }

  validation {
    condition = alltrue([
      for k, m in var.fallback_route_group_members : m.name == null || can(regex("^[a-zA-Z0-9_.:-]{1,64}$", m.name))
    ])
    error_message = "Every fallback_route_group_members[*].name, when set, must be 1-64 characters matching ^[a-zA-Z0-9_.:-]+$ (ACI naming rules)."
  }
}

variable "l3_outside_bindings" {
  description = <<-EOT
    L3Outs that consume this fallback route group (resource
    aci_relation_to_vrf_fallback_route_group, class l3extRsOutToFBRGroup, DN
    uni/tn-{name}/out-{name}/rsoutToFBRGroup-[{target}]), as a map keyed by a
    stable natural key — the L3Out DN itself. This is a "from-the-other-side"
    binding: the object is created under the referenced L3Out (`parent_dn`) and
    points its `target_dn` back at this fallback route group. Empty (the default)
    creates no bindings — an L3Out module may create the equivalent binding itself
    instead.

    map(object({
      l3_outside_dn = string                                    # REQUIRED. DN of the L3Out to bind, e.g. module.l3_outside.id (uni/tn-{name}/out-{name}).
      annotation    = optional(string, "orchestrator:terraform") # ACI annotation marker.
      annotations   = optional(map(string), {})                 # tagAnnotation {key,value} pairs as a {key = value} map.
      tags          = optional(map(string), {})                 # tagTag {key,value} pairs as a {key = value} map.
    }))
  EOT

  type = map(object({
    l3_outside_dn = string
    annotation    = optional(string, "orchestrator:terraform")
    annotations   = optional(map(string), {})
    tags          = optional(map(string), {})
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, b in var.l3_outside_bindings : can(regex("^uni/tn-[^/]+/out-[^/]+$", b.l3_outside_dn))
    ])
    error_message = "Every l3_outside_bindings[*].l3_outside_dn must be an L3Out DN of the form uni/tn-{tenant}/out-{name}."
  }
}
