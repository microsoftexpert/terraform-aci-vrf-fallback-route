# SCOPE.md — terraform-aci-vrf-fallback-route

## Design intent

Manage a Cisco ACI **VRF fallback route group** together with its **fallback routes**, its **fallback
next-hop members**, and the **L3Out bindings that consume it**, as one coherent unit, so a VRF's
last-resort routing behavior is authored, versioned, and reviewed atomically. The fallback route group
(`aci_vrf_fallback_route_group`, class `fvFBRGroup`, DN `uni/tn-{name}/ctx-{name}/fbrg-{name}`) is the
keystone; fallback routes (`aci_vrf_fallback_route`, class `fvFBRoute`) and fallback route group members
(`aci_vrf_fallback_route_group_member`, class `fvFBRMember`) are meaningless on their own and belong to the
group, so they live here. The parent VRF is owned by its own module and consumed by reference. L3Out
bindings (`aci_relation_to_vrf_fallback_route_group`, class `l3extRsOutToFBRGroup`) are modeled here as an
optional for_each because they exist to consume this keystone's DN as their `target_dn` — authoring them
alongside the group they bind to keeps the group's full set of consumers visible in one place, even though
the underlying object is created under the referenced L3Out.

## In scope

- `aci_vrf_fallback_route_group.this` — the fallback route group (single keystone), including the metadata
  tail and the `annotations` / `tags` key-value lists.
- `aci_vrf_fallback_route.this` — fallback routes under the group, created with `for_each` over a typed
  `fallback_routes` map keyed by a stable natural key (the prefix address).
- `aci_vrf_fallback_route_group_member.this` — fallback next-hop members under the group, created with
  `for_each` over a typed `fallback_route_group_members` map keyed by a stable natural key (the next-hop
  address).
- `aci_relation_to_vrf_fallback_route_group.this` — L3Out-side bindings to this group, created with
  `for_each` over a typed `l3_outside_bindings` map keyed by the L3Out DN. `parent_dn` is the referenced
  L3Out; `target_dn` is always this module's own keystone `id`.

## Out of scope / consumed by DN

- The parent VRF (`vrf_dn`) — owned by `terraform-aci-vrf`, consumed as the fallback route group's `parent_dn`.
- The L3Out(s) referenced by `l3_outside_bindings[*].l3_outside_dn` — owned by `terraform-aci-l3-outside` and
  consumed by DN; this module only creates the join object under that L3Out, it does not manage the L3Out
  itself. An L3Out module MAY instead author the equivalent binding on its own side — do not double-manage
  the same join from both modules in the same configuration.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `vrf_dn` | string (DN) | terraform-aci-vrf |
| `vrf_fallback_route_group` | `object({...})` | caller (name + metadata tail) |
| `fallback_routes` | `map(object({...}))` | caller |
| `fallback_route_group_members` | `map(object({...}))` | caller |
| `l3_outside_bindings[*].l3_outside_dn` | string (DN) | terraform-aci-l3-outside |

## 🔑 Required APIC Roles & Privileges

- Role `tenant-admin` (or a custom role with **tenant-networking** write privilege) scoped to the tenant's
  security domain, to create/modify the fallback route group, its routes, and its members.
- The same **tenant-networking** write privilege on the security domain(s) governing any L3Out targeted by
  `l3_outside_bindings`, since the binding object is created under that L3Out's DN.
- **Read** on the parent VRF and on any referenced L3Out.

## Cisco ACI Prerequisites

- A reachable APIC (`ACI_URL`) with the provider configured and authenticated by the caller (never in this
  module); in production, `insecure = false` with proper CA trust.
- APIC version 5.2(4d) or later — VRF fallback routing was introduced in that release train.
- The parent VRF exists (or is created in the same apply) so the provider's DN validation passes.
- Any L3Out named in `l3_outside_bindings` already exists.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | Fallback route group DN (`uni/tn-{name}/ctx-{name}/fbrg-{name}`) | downstream reference, L3Out bindings |
| `name` | Fallback route group name | composition / audit |
| `fallback_route_dns` | Map of fallback route key (prefix) → route DN | audits / downstream reference |
| `fallback_route_group_member_dns` | Map of member key (next-hop address) → member DN | audits / downstream reference |
| `l3_outside_binding_dns` | Map of binding key (L3Out DN) → relation DN | audits / downstream reference |

## Provider gotchas

- `vrf_fallback_route_group.name` is immutable (force-new) — a rename replaces the group along with every
  fallback route and member created under it.
- The parent is wired through `parent_dn` — the only parent attribute this resource exposes; there is no
  deprecated `tenant_dn`/`vrf_dn` resource attribute to avoid here.
- The live provider schema for `aci_vrf_fallback_route_group` also exposes `vrf_fallback_route` (a single
  nested attribute) and `vrf_fallback_route_group_members` (a nested set) directly on the keystone. This
  module leaves both unset on the keystone and manages routes/members exclusively through the dedicated
  `aci_vrf_fallback_route` / `aci_vrf_fallback_route_group_member` child resources, which support more than
  the single route the inline attribute allows and keep addressing stable via `for_each`. Do not also
  populate the keystone's inline attributes in the same configuration — the two paths manage the same
  underlying managed objects and will conflict.
- `aci_relation_to_vrf_fallback_route_group` is created under the **L3Out's** DN (`parent_dn`), not under the
  fallback route group — `target_dn` is what points back at this module's keystone `id`. Never wire the
  group's own `id` into this resource's `parent_dn`.
- `validate_relation_dn` (provider default `true`) fails apply if `l3_outside_bindings[*].l3_outside_dn`
  references an L3Out that does not exist — fix the missing L3Out rather than disabling validation.
- All four resources are migrated (plugin-framework) shape: `annotations` / `tags` are typed `{key, value}`
  lists, assigned with `=`, not HCL `block {}` stanzas.

## Design decisions

- Per this module suite's composite convention, the keystone is `aci_vrf_fallback_route_group.this` and
  routes/members/bindings are `for_each` maps keyed by a stable natural key (never `count`), so adding or
  removing one entry never churns the others.
- Per this suite's secure-by-default convention, the minimal call creates only the fallback route group
  with the `orchestrator:terraform` annotation preserved — no routes, members, or L3Out bindings until the
  caller populates the corresponding maps.
- Per this suite's type-is-the-contract convention, `prefix_address` and `fallback_member` are validated at
  plan time for IPv4/IPv6 shape, and `annotations` / `tags` are accepted as `{key = value}` maps and
  converted to the provider's list shape.
- Per this suite's identity convention, the group's `id` (its DN) is emitted first, followed by maps of
  route, member, and binding DNs, for downstream wiring.
- Per this suite's module-coherence convention, the "from-the-other-side" L3Out binding
  (`aci_relation_to_vrf_fallback_route_group`) is modeled here rather than excluded, because its `target_dn`
  always points at this keystone — authoring it alongside the group keeps every consumer of a given
  fallback route group visible from one place.
