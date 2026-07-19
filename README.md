# 💙 Cisco ACI **VRF Fallback Route Group** Terraform Module

> Manage a Cisco ACI **VRF fallback route group** and its fallback routes, next-hop members, and L3Out bindings — the VRF's last-resort routing container (class `fvFBRGroup`, DN `uni/tn-{name}/ctx-{name}/fbrg-{name}`) — as a typed, secure-by-default building block targeting `CiscoDevNet/aci ~> 2.20`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.3.0-7B42BC?logo=terraform&logoColor=white)
![Provider](https://img.shields.io/badge/CiscoDevNet%2Faci-~%3E%202.20-00BCEB?logo=cisco&logoColor=white)
![Module Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Type](https://img.shields.io/badge/type-composite-8957E5)
![Resources](https://img.shields.io/badge/resources-4-2E7D32)

## 🧩 Overview

This module manages an ACI VRF fallback route group together with its routes, next-hop members, and L3Out
bindings as one coherent, secure-by-default unit:

- 🧭 **The fallback route group** (`aci_vrf_fallback_route_group.this`) — a VRF's named container of static
  fallback routing state in the ACI Management Information Tree (MIT), addressed by the Distinguished Name
  `uni/tn-{tenant}/ctx-{vrf}/fbrg-{name}`.
- 🛣️ **Fallback routes** (`aci_vrf_fallback_route.this`, `for_each`) — the fallback prefixes the VRF steers
  to when its normal routing table has no match, keyed by a stable natural key (the prefix address).
- 🔀 **Fallback route group members** (`aci_vrf_fallback_route_group_member.this`, `for_each`) — the
  next-hop addresses the group steers unmatched traffic toward, keyed by a stable natural key (the next-hop
  address).
- 🔗 **L3Out bindings** (`aci_relation_to_vrf_fallback_route_group.this`, `for_each`) — the reverse-side
  join objects, created under each referenced L3Out, that point back at this fallback route group.
- 🏷️ **The ACI metadata tail** — `annotation` (preserved as `orchestrator:terraform`), `name_alias`, and
  `description`, plus the `annotations` / `tags` key-value lists.
- 🔑 **Scope, not credentials** — the fallback route group takes its parent VRF DN (`vrf_dn`) as a required
  input; authentication and the APIC URL are the caller's provider concern and are never module variables.

> 💡 **Why it matters:** VRF fallback routing is what keeps otherwise-unroutable traffic from being silently
> dropped — steering it to a firewall, a default gateway of last resort, or another designated next hop.
> Because a fallback route group, its routes, and its members are meaningless in isolation, this module
> keeps them atomic: a reviewer sees the complete fallback posture for a VRF in one diff, and the group's
> `id` is the single reference downstream L3Out modules bind to.

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support
in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules
actively maintained and continually improving. Thank you for being part of the community!

## 🗺️ Where this fits in the family

```mermaid
graph LR
  vrf["terraform-aci-vrf"]:::sib
  fbr["terraform-aci-vrf-fallback-route (this module)"]:::this
  fvfbrg["aci_vrf_fallback_route_group - class fvFBRGroup - DN uni/tn-{t}/ctx-{v}/fbrg-{n}"]:::keystone
  route["aci_vrf_fallback_route - class fvFBRoute (for_each)"]:::keystone
  member["aci_vrf_fallback_route_group_member - class fvFBRMember (for_each)"]:::keystone
  rel["aci_relation_to_vrf_fallback_route_group - class l3extRsOutToFBRGroup (for_each)"]:::keystone
  l3out["terraform-aci-l3-outside"]:::sib

  vrf -->|"vrf_dn"| fbr
  fbr -->|"manages"| fvfbrg
  fbr -->|"for_each fallback_routes"| route
  fbr -->|"for_each fallback_route_group_members"| member
  fbr -->|"for_each l3_outside_bindings"| rel
  l3out -->|"l3_outside_dn (parent of the binding)"| rel
  rel -->|"target_dn = this group's id"| fvfbrg

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef keystone fill:#0D274D,color:#fff,stroke:#0D274D;
  classDef sib fill:#f5f5f5,color:#333,stroke:#cccccc;
```

The fallback route group sits under its parent VRF (via `vrf_dn`) and owns the routes and members that give
it meaning. Its `id` is what any L3Out — whether bound here via `l3_outside_bindings` or from the L3Out
module's own side — points its binding's `target_dn` at.

## 🧬 What this module builds

```mermaid
graph TD
  vdn["vrf_dn (required)"]:::in
  fgi["vrf_fallback_route_group object (name + metadata tail)"]:::in
  fr["fallback_routes map (for_each)"]:::in
  frm["fallback_route_group_members map (for_each)"]:::in
  lob["l3_outside_bindings map (for_each)"]:::in
  this["aci_vrf_fallback_route_group.this (keystone, fvFBRGroup)"]:::this
  route["aci_vrf_fallback_route.this (for_each, fvFBRoute)"]:::this
  member["aci_vrf_fallback_route_group_member.this (for_each, fvFBRMember)"]:::this
  rel["aci_relation_to_vrf_fallback_route_group.this (for_each, l3extRsOutToFBRGroup)"]:::this
  oid["output: id (group DN)"]:::out
  ofr["output: fallback_route_dns (map)"]:::out
  ofrm["output: fallback_route_group_member_dns (map)"]:::out
  olob["output: l3_outside_binding_dns (map)"]:::out

  vdn --> this
  fgi --> this
  this --> route
  fr --> route
  this --> member
  frm --> member
  this --> rel
  lob --> rel
  this --> oid
  route --> ofr
  member --> ofrm
  rel --> olob

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef in fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef out fill:#eeeeff,color:#333,stroke:#9999ff;
```

**Resource inventory**

| Resource | Name | Cardinality | Role |
|---|---|---|---|
| `aci_vrf_fallback_route_group` | `this` | 1 (keystone) | The fallback route group (`fvFBRGroup`). |
| `aci_vrf_fallback_route` | `this` | 0..N (`for_each` over `fallback_routes`) | Fallback prefixes under the group (`fvFBRoute`). |
| `aci_vrf_fallback_route_group_member` | `this` | 0..N (`for_each` over `fallback_route_group_members`) | Fallback next-hop members under the group (`fvFBRMember`). |
| `aci_relation_to_vrf_fallback_route_group` | `this` | 0..N (`for_each` over `l3_outside_bindings`) | L3Out-side bindings pointing at the group (`l3extRsOutToFBRGroup`). |

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.3.0` (uses `optional()` object defaults) |
| Provider | `CiscoDevNet/aci ~> 2.20` |
| Provider block | **None in this module** — the caller configures and authenticates the provider (username/password, X.509 signature, or login domain) out of band. |
| Scope | VRF-scoped — requires a parent `vrf_dn`. |

**Schema notes that bite** (verified against the live provider schema):

- 🔒 **`vrf_fallback_route_group.name` is immutable.** Changing it forces replacement of the group — and
  every fallback route and member created under it. Treat renames as migrations.
- ⚠️ **The parent is wired through `parent_dn` — there is no `tenant_dn`/`vrf_dn` resource attribute to
  avoid here.** Unlike some other ACI resources, `aci_vrf_fallback_route_group` exposes only `parent_dn`;
  this module wires the parent VRF exclusively through it.
- ⚠️ **The keystone's own schema also exposes inline `vrf_fallback_route` (single) and
  `vrf_fallback_route_group_members` (set) nested attributes.** This module deliberately leaves both unset
  on the keystone and manages routes/members through the dedicated child resources instead — the inline
  attribute caps at one route, while the dedicated resource supports any number via `for_each`. Do not
  populate the keystone's inline attributes in the same configuration; the two paths manage the same
  underlying managed objects and will conflict.
- ℹ️ **All four resources are migrated (plugin-framework) shape.** `annotations` / `tags` are typed
  `{key, value}` lists, assigned with `=`, not HCL `block {}` stanzas.
- ⚠️ **`aci_relation_to_vrf_fallback_route_group` is created under the L3Out, not under this group.** Its
  `parent_dn` is the referenced L3Out's DN; `target_dn` is what points back at this module's keystone `id`.
  Reversing the two is a common mistake when wiring this resource by hand.
- ⚠️ **`validate_relation_dn` (provider default `true`)** fails the apply if
  `l3_outside_bindings[*].l3_outside_dn` references an L3Out that does not yet exist — create the L3Out
  first, or in the same apply.
- ℹ️ **APIC version floor.** VRF fallback routing (and all four resources in this module) requires APIC
  5.2(4d) or later.

## 🔑 Required APIC Roles & Privileges

Scope the caller's APIC login to the least privilege this module needs:

- **Create / modify the fallback route group, its routes, and its members:** the `tenant-admin` role (or a
  custom role with **tenant-networking** write privilege), scoped to the tenant's own security domain.
- **Create L3Out bindings:** the same **tenant-networking** write privilege on the security domain(s)
  governing any L3Out named in `l3_outside_bindings`, since the join object is created under that L3Out's
  DN.
- **Referenced VRF and L3Out(s):** **read** privilege on each object referenced by `vrf_dn` and
  `l3_outside_bindings`.

The module never sees a credential — authentication is a provider/caller concern supplied out of band (e.g.
`ACI_USERNAME` / `ACI_PASSWORD`, or `ACI_PRIVATE_KEY` / `ACI_CERT_NAME` for signature-based auth).

## Cisco ACI Prerequisites

- A reachable Cisco APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider and is at least
  5.2(4d), with the provider configured and authenticated by the caller. In production, set
  `insecure = false` with proper CA trust — the provider's own default (`insecure = true`) is not a safe
  steady state.
- The parent VRF (`vrf_dn`) already exists.
- Any L3Out named in `l3_outside_bindings` already exists so the provider's DN validation passes.

## 📁 Module Structure

```
terraform-aci-vrf-fallback-route/
├── providers.tf     # terraform{} + required_providers (aci ~> 2.20); no provider block
├── variables.tf     # vrf_dn + vrf_fallback_route_group object + fallback_routes / fallback_route_group_members / l3_outside_bindings maps
├── main.tf          # aci_vrf_fallback_route_group.this (keystone) + three for_each child resources
├── outputs.tf       # id (the group DN) first, then name and the three child-DN maps
├── README.md        # this document
├── SCOPE.md         # cross-module contract (scope, consumes/emits, roles, prerequisites)
├── LICENSE          # MIT
└── .gitignore       # canonical library ignore set
```

## ⚙️ Quick Start

```hcl
# The caller configures the provider (authentication is out of band).
provider "aci" {
  # username / password, or private_key + cert_name for signature auth;
  # url = "https://apic.example.com"; set insecure = false in production.
}

module "fallback_route_group" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vrf-fallback-route.git?ref=v1.0.0"

  vrf_dn                    = module.vrf.id # from terraform-aci-vrf
  vrf_fallback_route_group  = { name = "internet-fallback" }
}

output "fallback_route_group_dn" {
  value = module.fallback_route_group.id # pass this to an L3Out's binding, if wired from that side
}
```

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Typical source |
|---|---|---|
| `vrf_dn` | string (DN) | terraform-aci-vrf |
| `vrf_fallback_route_group` | `object({...})` | caller (name + metadata tail) |
| `fallback_routes` | `map(object({...}))` | caller |
| `fallback_route_group_members` | `map(object({...}))` | caller |
| `l3_outside_bindings` | `map(object({...}))` | caller, DNs from terraform-aci-l3-outside |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | Fallback route group DN (`uni/tn-{tenant}/ctx-{vrf}/fbrg-{name}`) — primary reference | downstream reference, L3Out bindings |
| `name` | Fallback route group name | composition / audit |
| `fallback_route_dns` | Map of fallback route key (prefix) → route DN | audits / downstream reference |
| `fallback_route_group_member_dns` | Map of member key (next-hop address) → member DN | audits / downstream reference |
| `l3_outside_binding_dns` | Map of binding key (L3Out DN) → relation DN | audits / downstream reference |

## 📚 Example Library

<details><summary><strong>1 · Minimal — a fallback route group with secure defaults</strong></summary>

```hcl
module "fallback_route_group" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vrf-fallback-route.git?ref=v1.0.0"

  vrf_dn                    = module.vrf.id
  vrf_fallback_route_group  = { name = "internet-fallback" }
}
```

> 💡 The minimal call creates only the fallback route group. `annotation` is preserved as
> `orchestrator:terraform`, and no routes, members, or L3Out bindings are created until the corresponding
> maps are populated.
</details>

<details><summary><strong>2 · Description and GUI alias</strong></summary>

```hcl
module "fallback_route_group" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vrf-fallback-route.git?ref=v1.0.0"

  vrf_dn = module.vrf.id
  vrf_fallback_route_group = {
    name        = "internet-fallback"
    name_alias  = "Internet Fallback"
    description = "Fallback for traffic with no matching route in core-vrf"
  }
}
```

> ℹ️ `name_alias` is a display alias shown in the APIC GUI; `name` remains the immutable identity encoded in
> the DN.
</details>

<details><summary><strong>3 · A single fallback route</strong></summary>

```hcl
module "fallback_route_group" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vrf-fallback-route.git?ref=v1.0.0"

  vrf_dn                   = module.vrf.id
  vrf_fallback_route_group = { name = "internet-fallback" }

  fallback_routes = {
    "0.0.0.0/0" = { prefix_address = "0.0.0.0/0" }
  }
}
```

> 💡 `fallback_routes` is a map keyed by a stable natural key — here the prefix itself — so adding a second
> route later never disturbs this one's address in state.
</details>

<details><summary><strong>4 · Multiple fallback routes (dual-stack)</strong></summary>

```hcl
module "fallback_route_group" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vrf-fallback-route.git?ref=v1.0.0"

  vrf_dn                   = module.vrf.id
  vrf_fallback_route_group = { name = "internet-fallback" }

  fallback_routes = {
    "0.0.0.0/0" = { prefix_address = "0.0.0.0/0" }
    "::/0"      = { prefix_address = "::/0" }
  }
}
```

> ℹ️ Each map entry becomes its own `aci_vrf_fallback_route` resource under the group via `for_each` —
> order-independent, and safe to add or remove entries without touching the others.
</details>

<details><summary><strong>5 · A single next-hop member</strong></summary>

```hcl
module "fallback_route_group" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vrf-fallback-route.git?ref=v1.0.0"

  vrf_dn                   = module.vrf.id
  vrf_fallback_route_group = { name = "internet-fallback" }

  fallback_route_group_members = {
    "198.51.100.1" = { fallback_member = "198.51.100.1" }
  }
}
```

> 💡 `fallback_route_group_members` is a next-hop analog of `fallback_routes` — keyed by the address itself
> so members can be added or removed independently.
</details>

<details><summary><strong>6 · Multiple next-hop members for redundancy</strong></summary>

```hcl
module "fallback_route_group" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vrf-fallback-route.git?ref=v1.0.0"

  vrf_dn                   = module.vrf.id
  vrf_fallback_route_group = { name = "internet-fallback" }

  fallback_route_group_members = {
    "198.51.100.1" = { fallback_member = "198.51.100.1" }
    "198.51.100.2" = { fallback_member = "198.51.100.2" }
  }
}
```

> ℹ️ APIC load-shares fallback traffic across every configured member — list each redundant next hop as its
> own map entry.
</details>

<details><summary><strong>7 · Routes and members together (a complete fallback posture)</strong></summary>

```hcl
module "fallback_route_group" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vrf-fallback-route.git?ref=v1.0.0"

  vrf_dn                   = module.vrf.id
  vrf_fallback_route_group = { name = "internet-fallback" }

  fallback_routes = {
    "0.0.0.0/0" = { prefix_address = "0.0.0.0/0" }
  }

  fallback_route_group_members = {
    "198.51.100.1" = { fallback_member = "198.51.100.1" }
  }
}
```

> 💡 A fallback route group typically needs both at least one route (what traffic it covers) and at least
> one member (where it goes) to have any operational effect.
</details>

<details><summary><strong>8 · Binding an existing L3Out to this fallback route group</strong></summary>

```hcl
module "fallback_route_group" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vrf-fallback-route.git?ref=v1.0.0"

  vrf_dn                   = module.vrf.id
  vrf_fallback_route_group = { name = "internet-fallback" }

  l3_outside_bindings = {
    (module.l3_outside.id) = { l3_outside_dn = module.l3_outside.id }
  }
}
```

> ⚠️ `aci_relation_to_vrf_fallback_route_group` is created **under the L3Out**, with `target_dn` pointing
> back at this group. The referenced L3Out must already exist — the provider's `validate_relation_dn` check
> fails the apply otherwise.
</details>

<details><summary><strong>9 · Multiple L3Outs consuming the same fallback route group</strong></summary>

```hcl
module "fallback_route_group" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vrf-fallback-route.git?ref=v1.0.0"

  vrf_dn                   = module.vrf.id
  vrf_fallback_route_group = { name = "internet-fallback" }

  l3_outside_bindings = {
    (module.internet_l3out.id) = { l3_outside_dn = module.internet_l3out.id }
    (module.partner_l3out.id)  = { l3_outside_dn = module.partner_l3out.id }
  }
}
```

> ℹ️ Any number of L3Outs can bind to the same fallback route group; each becomes its own
> `aci_relation_to_vrf_fallback_route_group` join object.
</details>

<details><summary><strong>10 · User metadata via the annotations and tags lists</strong></summary>

```hcl
module "fallback_route_group" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vrf-fallback-route.git?ref=v1.0.0"

  vrf_dn = module.vrf.id
  vrf_fallback_route_group = {
    name = "internet-fallback"
    annotations = {
      "cost-center" = "CC-4021"
      "environment" = "production"
    }
    tags = {
      "tier" = "gold"
    }
  }
}
```

> ℹ️ `annotations` and `tags` are given as ergonomic `{ key = value }` maps and rendered as the ACI
> `tagAnnotation` / `tagTag` `{key, value}` lists.
</details>

<details><summary><strong>11 · A custom annotation marker</strong></summary>

```hcl
module "fallback_route_group" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vrf-fallback-route.git?ref=v1.0.0"

  vrf_dn = module.vrf.id
  vrf_fallback_route_group = {
    name       = "internet-fallback"
    annotation = "orchestrator:terraform:platform-team"
  }
}
```

> 🔒 Keep the `orchestrator:terraform` prefix so Terraform-managed objects stay identifiable in APIC. This
> suite defaults `annotation` to `orchestrator:terraform`; override it only to extend, not to erase, that
> marker.
</details>

<details><summary><strong>12 · Named routes and members (distinguishing the object name from the key)</strong></summary>

```hcl
module "fallback_route_group" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vrf-fallback-route.git?ref=v1.0.0"

  vrf_dn                   = module.vrf.id
  vrf_fallback_route_group = { name = "internet-fallback" }

  fallback_routes = {
    "0.0.0.0/0" = {
      prefix_address = "0.0.0.0/0"
      name           = "default-fallback"
      description    = "Catch-all fallback prefix"
    }
  }

  fallback_route_group_members = {
    "198.51.100.1" = {
      fallback_member = "198.51.100.1"
      name            = "fw-primary"
      description     = "Primary firewall next hop"
    }
  }
}
```

> ℹ️ The map key is the stable `for_each` address; the optional `name` field is a separate, human-readable
> object name — set it when you want a friendlier identity in the APIC GUI than the raw prefix/address.
</details>

<details><summary><strong>13 · Many fallback route groups from one definition (caller-side for_each)</strong></summary>

```hcl
locals {
  fallback_groups = {
    "internet-fallback" = { name = "internet-fallback" }
    "partner-fallback"  = { name = "partner-fallback" }
  }
}

module "fallback_route_groups" {
  source   = "git::https://github.com/microsoftexpert/terraform-aci-vrf-fallback-route.git?ref=v1.0.0"
  for_each = local.fallback_groups

  vrf_dn                   = module.vrf.id
  vrf_fallback_route_group = each.value
}

output "fallback_route_group_dns" {
  value = { for k, m in module.fallback_route_groups : k => m.id }
}
```

> 💡 Instantiate the module with `for_each` at the caller level to manage a fleet of fallback route groups
> from a single, auditable map.
</details>

<details><summary><strong>14 · Reading outputs for downstream wiring</strong></summary>

```hcl
module "fallback_route_group" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vrf-fallback-route.git?ref=v1.0.0"

  vrf_dn                   = module.vrf.id
  vrf_fallback_route_group = { name = "internet-fallback" }
}

output "fallback_route_group_dn" { value = module.fallback_route_group.id }
output "fallback_route_group_name" { value = module.fallback_route_group.name }
```

</details>

<details><summary><strong>15 · 🏗️ End-to-end composition — tenant → VRF → fallback route group → L3Out binding</strong></summary>

```hcl
provider "aci" {
  # configured + authenticated by the caller; insecure = false in production
}

# 1) The tenant — the root everything nests under.
module "tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"
  tenant = { name = "core-prod", description = "Core production tenant" }
}

# 2) A VRF in the tenant — the L3 context this fallback route group belongs to.
module "vrf" {
  source    = "git::https://github.com/microsoftexpert/terraform-aci-vrf.git?ref=v1.0.0"
  tenant_dn = module.tenant.id
  vrf       = { name = "core-vrf" }
}

# 3) This module: a fallback route group with a default route and a firewall next hop.
module "fallback_route_group" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vrf-fallback-route.git?ref=v1.0.0"

  vrf_dn                   = module.vrf.id
  vrf_fallback_route_group = { name = "internet-fallback" }

  fallback_routes = {
    "0.0.0.0/0" = { prefix_address = "0.0.0.0/0" }
  }

  fallback_route_group_members = {
    "198.51.100.1" = { fallback_member = "198.51.100.1" }
  }
}

# 4) An L3Out, bound to the fallback route group from this module's side.
module "l3_outside" {
  source    = "git::https://github.com/microsoftexpert/terraform-aci-l3-outside.git?ref=v1.0.0"
  tenant_dn = module.tenant.id
  l3_outside = {
    name            = "internet-l3out"
    relation_to_vrf = { vrf_name = module.vrf.name }
  }
}

module "fallback_route_group_bound" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-vrf-fallback-route.git?ref=v1.0.0"

  vrf_dn                   = module.vrf.id
  vrf_fallback_route_group = { name = "internet-fallback-bound" }

  l3_outside_bindings = {
    (module.l3_outside.id) = { l3_outside_dn = module.l3_outside.id }
  }
}

output "fallback_route_group_dn" { value = module.fallback_route_group.id }
```

> 🏗️ One tenant and one VRF in; a fallback routing posture — a default route, a firewall next hop, and an
> L3Out binding — out. Every downstream reference is a plain DN: the L3Out module supplies
> `l3_outside_dn`, and this module's `id` is what any binding, from either side, ultimately targets.
</details>

## 📥 Inputs

| Name | Type | Required | Default | Description |
|---|---|:--:|---|---|
| `vrf_dn` | `string` | ✅ | — | Parent VRF DN (`uni/tn-{name}/ctx-{name}`); wired to the group's `parent_dn`. |
| `vrf_fallback_route_group` | `object({...})` | ✅ | — | The fallback route group: name and metadata tail. |
| `fallback_routes` | `map(object({...}))` | ➖ | `{}` | Fallback prefixes under the group, keyed by a stable natural key. |
| `fallback_route_group_members` | `map(object({...}))` | ➖ | `{}` | Fallback next-hop members under the group, keyed by a stable natural key. |
| `l3_outside_bindings` | `map(object({...}))` | ➖ | `{}` | L3Out-side bindings that consume this group, keyed by the L3Out DN. |

<details><summary><strong>Full input schema (from <code>variables.tf</code>)</strong></summary>

```hcl
variable "vrf_dn" {
  type = string
  # validation: must match ^uni/tn-[^/]+/ctx-[^/]+$ (a VRF DN)
}

variable "vrf_fallback_route_group" {
  type = object({
    name        = string                                     # REQUIRED, immutable (force-new), 1-64 chars
    annotation  = optional(string, "orchestrator:terraform") # ACI annotation marker (kept identifiable)
    name_alias  = optional(string, null)                     # GUI display alias
    description = optional(string, null)                     # free-form description
    annotations = optional(map(string), {})                  # tagAnnotation {key,value} pairs as a {key = value} map
    tags        = optional(map(string), {})                  # tagTag {key,value} pairs as a {key = value} map
  })
  # validation: name length/charset
}

variable "fallback_routes" {
  type = map(object({
    prefix_address = string                                    # REQUIRED. IPv4/IPv6 CIDR, e.g. "0.0.0.0/0".
    name           = optional(string, null)                     # Object name, distinct from the map key.
    name_alias     = optional(string, null)
    description    = optional(string, null)
    annotation     = optional(string, "orchestrator:terraform")
    annotations    = optional(map(string), {})
    tags           = optional(map(string), {})
  }))
  default = {}
  # validations: prefix_address CIDR shape; name length/charset when set
}

variable "fallback_route_group_members" {
  type = map(object({
    fallback_member = string                                    # REQUIRED. IPv4/IPv6 address, e.g. "198.51.100.1".
    name            = optional(string, null)                     # Object name, distinct from the map key.
    name_alias      = optional(string, null)
    description     = optional(string, null)
    annotation      = optional(string, "orchestrator:terraform")
    annotations     = optional(map(string), {})
    tags            = optional(map(string), {})
  }))
  default = {}
  # validations: fallback_member address shape; name length/charset when set
}

variable "l3_outside_bindings" {
  type = map(object({
    l3_outside_dn = string                                    # REQUIRED. DN of the L3Out to bind (uni/tn-{name}/out-{name}).
    annotation    = optional(string, "orchestrator:terraform")
    annotations   = optional(map(string), {})
    tags          = optional(map(string), {})
  }))
  default = {}
  # validation: l3_outside_dn must match ^uni/tn-[^/]+/out-[^/]+$
}
```

</details>

## 🧾 Outputs

| Output | Description | Notes |
|---|---|---|
| `id` | Fallback route group Distinguished Name (`uni/tn-{tenant}/ctx-{vrf}/fbrg-{name}`) | Primary cross-module reference. |
| `name` | Fallback route group name | For composition / audit. |
| `fallback_route_dns` | Map of fallback route key (prefix) → route DN | For downstream reference / audit. |
| `fallback_route_group_member_dns` | Map of member key (next-hop address) → member DN | For downstream reference / audit. |
| `l3_outside_binding_dns` | Map of binding key (L3Out DN) → relation DN | For downstream reference / audit. |

## 🧠 Architecture Notes

- **One keystone, three `for_each` children.** `aci_vrf_fallback_route_group.this` is the keystone;
  `aci_vrf_fallback_route.this`, `aci_vrf_fallback_route_group_member.this`, and
  `aci_relation_to_vrf_fallback_route_group.this` are each iterated with `for_each` over their own typed map
  because routes, members, and L3Out bindings are meaningless without the group they belong to.
- **Parent wired through `parent_dn` only.** `aci_vrf_fallback_route_group` exposes no deprecated
  `tenant_dn`/`vrf_dn` resource attribute to avoid — `parent_dn` is the only parent attribute it has, and it
  is set to `var.vrf_dn` directly.
- **Inline nested attributes deliberately left unset.** The keystone's live schema also exposes
  `vrf_fallback_route` (single) and `vrf_fallback_route_group_members` (set) as nested attributes on
  `aci_vrf_fallback_route_group` itself. This module never sets them, so the dedicated child resources are
  the single source of truth for routes and members — avoiding two management paths for the same managed
  objects.
- **A join resource pointed the other way.** `aci_relation_to_vrf_fallback_route_group`'s `parent_dn` is the
  referenced L3Out, not this keystone; only its `target_dn` references the group. `main.tf` wires
  `target_dn = aci_vrf_fallback_route_group.this.id` explicitly on every entry so this is never backwards.
- **Stable `for_each` keys.** `fallback_routes` is keyed by prefix address, `fallback_route_group_members`
  by next-hop address, and `l3_outside_bindings` by L3Out DN — each a stable natural key, so inserting or
  removing one entry never disturbs another's address in state, unlike a `count`-indexed list.
- **Null-when-empty for lists.** `annotations` / `tags` are passed as `null` (not an empty list) on every
  resource when the caller supplies none, so the module never fights provider-computed state or produces a
  spurious diff.
- **Secure by omission.** The minimal call creates only the fallback route group with the
  `orchestrator:terraform` annotation preserved — nothing routes, nothing binds, until the caller populates
  the maps.

## 🧱 Design Principles

| Concern | Secure default | How to opt out (deliberately) |
|---|---|---|
| `fallback_routes` | `{}` — no fallback prefixes managed | Populate the map to steer specific unmatched traffic. |
| `fallback_route_group_members` | `{}` — no next hops managed | Populate the map to designate fallback destinations. |
| `l3_outside_bindings` | `{}` — no L3Out consumes this group by default | Populate the map (or bind from the L3Out module's own side) to opt an L3Out in. |
| `vrf_fallback_route_group.annotation` | `orchestrator:terraform` — Terraform-managed objects stay identifiable in APIC | Extend the marker; do not blank it. |
| `annotations` / `tags` | `{}` — no user metadata, no spurious diffs | Populate the maps explicitly. |
| Transport (provider) | This suite instructs callers to set `insecure = false` with CA trust | The provider default is `insecure = true`; do not keep it as a steady state. |
| Secrets | None accepted or emitted | n/a — this module carries no secret material; credentials are provider config. |

## 🚀 Runbook

```bash
# From the module directory (offline, no credentials, no backend):
terraform init -backend=false
terraform validate
terraform fmt -check
```

- Pin the module by immutable tag: `?ref=v1.0.0` — never a branch.
- This module is plan-only from the library's perspective. A human runs `terraform plan` / `apply` against a
  sub-production APIC from their own pipeline, with a login scoped to the permissions above. No cloud apply
  happens here.

## 🧪 Testing

The offline proof gate for this module:

- ✅ `terraform validate` — parses the module, resolves the `vrf_fallback_route_group`, `fallback_routes`,
  `fallback_route_group_members`, and `l3_outside_bindings` object types, runs the name/DN-shape
  validations, and confirms every argument exists in the provider schema.
- ✅ `terraform fmt -check` — canonical formatting.
- ⛔ **Not exercised offline** (only a real `plan` / `apply` against an APIC covers these): DN validation of
  `vrf_dn` and `l3_outside_bindings[*].l3_outside_dn` (server-side `validate_relation_dn`), APIC-side
  name-collision and prefix-overlap checks, APIC minimum-version enforcement (5.2(4d)+), and the computed
  DNs returned as `id` / the three child-DN maps.

## 💬 Example Output

```text
$ terraform output
id   = "uni/tn-core-prod/ctx-core-vrf/fbrg-internet-fallback"
name = "internet-fallback"
fallback_route_dns = {
  "0.0.0.0/0" = "uni/tn-core-prod/ctx-core-vrf/fbrg-internet-fallback/pfx-[0.0.0.0/0]"
}
fallback_route_group_member_dns = {
  "198.51.100.1" = "uni/tn-core-prod/ctx-core-vrf/fbrg-internet-fallback/nexthop-[198.51.100.1]"
}
l3_outside_binding_dns = {}
```

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `vrf_fallback_route_group.name must be 1-64 characters` | Name is empty or too long | Use a 1-64 character name. |
| `vrf_fallback_route_group.name may contain only letters, digits, and the characters _ . : -` | Name has spaces or unsupported characters | Remove spaces/special characters (ACI naming rules). |
| Changing `vrf_fallback_route_group.name` wants to destroy/recreate the group | `name` is immutable (force-new) | Treat a rename as a migration; expect the group and its routes/members to be replaced. |
| `Every fallback_routes[*].prefix_address must be an IPv4 or IPv6 prefix in CIDR form` | A route entry is missing the `/prefix-length` suffix or has an invalid address | Supply a valid CIDR, e.g. `0.0.0.0/0` or `2001:db8::/32`. |
| `Every fallback_route_group_members[*].fallback_member must be an IPv4 or IPv6 address` | A member entry has an invalid address | Supply a plain IPv4 or IPv6 address (no CIDR suffix). |
| `Every l3_outside_bindings[*].l3_outside_dn must be an L3Out DN of the form uni/tn-{tenant}/out-{name}` | A binding entry has the wrong DN shape | Pass the L3Out module's `id` output, not another object's DN. |
| Apply fails validating an L3Out binding | The referenced L3Out does not exist yet | Create the L3Out first (or in the same apply); do not disable `validate_relation_dn`. |
| Traffic with no matching route is still dropped | No `fallback_routes` / `fallback_route_group_members` populated, or no L3Out bound | Confirm both maps are populated and the intended L3Out consumes this group. |
| `Post ... 401` / authentication error | Provider not configured or wrong credentials | Configure the `aci` provider with valid credentials and `url`; prefer signature auth for automation. |

## 🔗 Related Docs

- Cisco ACI provider — [`aci_vrf_fallback_route_group`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/vrf_fallback_route_group)
- Cisco ACI provider — [`aci_vrf_fallback_route`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/vrf_fallback_route)
- Cisco ACI provider — [`aci_vrf_fallback_route_group_member`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/vrf_fallback_route_group_member)
- Cisco ACI provider — [`aci_relation_to_vrf_fallback_route_group`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/relation_to_vrf_fallback_route_group)
- Cisco ACI provider — [provider configuration & authentication](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs)
- Cisco APIC object model — classes `fvFBRGroup` (fallback route group), `fvFBRoute` (fallback route),
  `fvFBRMember` (fallback next-hop member), and `l3extRsOutToFBRGroup` (L3Out binding).
- Sibling modules: `terraform-aci-tenant`, `terraform-aci-vrf`, `terraform-aci-l3-outside`.
- This module's `SCOPE.md` — the cross-module contract.

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
