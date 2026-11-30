# Azure Resource Viewer — Mermaid Diagrams

Visual reference for the Azure / Entra footprint shortcuts (Epic #265) in `powcuts_by_cli/azresources_data.ps1` (fetch + tenant-keyed cache), `azresources_views.ps1` (terminal `az-Show-Az*` views), `azresources_viewer.ps1` (localhost server), the shared `localhost_viewer.ps1` plumbing, and the `azure-viewer/` front-end. Sibling of [`azure-devops-diagrams.md`](azure-devops-diagrams.md).

- [1. High-level data flow](#1-high-level-data-flow)
- [2. `az-Sync-AzResources` — per-tile fetch and cache write](#2-az-sync-azresources--per-tile-fetch-and-cache-write)
- [3. `az-Start-AzResourceViewer` — request routing](#3-az-start-azresourceviewer--request-routing)
- [4. Per-tile refresh from the browser](#4-per-tile-refresh-from-the-browser)

---

## 1. High-level data flow

Only `az-Sync-AzResources` and the viewer's per-tile refresh call `az`. Both go through `Update-AzResourcesTile`. Everything else reads the cache. The `az` login stays in the Azure CLI's token store: nothing here reads or forwards a token.

```mermaid
flowchart LR
    subgraph AzCli["az CLI (holds the login)"]
        ARM["ARM:<br/>account list, role assignment list,<br/>identity list, resource list"]
        Graph["Entra / Graph:<br/>ad signed-in-user show / ad sp show (object id),<br/>ad app/sp list,<br/>az rest me/transitiveMemberOf, me/ownedObjects"]
    end

    subgraph Writers["Writers (expensive)"]
        Sync["az-Sync-AzResources<br/>[-Tile] [-AllApps]"]
        Refresh["POST /api/tiles/&lt;name&gt;/refresh<br/>(azresources_viewer.ps1)"]
        Update["Update-AzResourcesTile<br/>→ Invoke-AzResourcesTileFetch<br/>(field allow-lists only)"]
    end

    subgraph Cache["$HOME/.bashcuts-az-resources-app/cache/&lt;tenantId&gt;/"]
        Roles["roles.json"]
        Groups["groups.json"]
        Apps["apps.json"]
        Ids["identities.json"]
    end

    subgraph Readers["Readers (cheap, no network)"]
        Show["az-Show-AzRoleAssignments<br/>az-Show-AzGroupMemberships<br/>az-Show-AzAppRegistrations<br/>az-Show-AzManagedIdentities<br/>az-Show-AzExpiringCredentials"]
        Get["GET /api/tiles/&lt;name&gt;"]
        Page["azure-viewer/<br/>index.html + app.js + styles.css<br/>(127.0.0.1:8771)"]
    end

    Sync --> Update
    Refresh --> Update
    Update --> ARM
    Update --> Graph
    Update -->|Write-LocalViewerTileCache| Cache
    Cache -->|Read-AzResourcesTileModel| Show
    Cache -->|Read-AzResourcesTileModel| Get
    Get --> Page
    Page -->|refresh button| Refresh
```

---

## 2. `az-Sync-AzResources` — per-tile fetch and cache write

Each tile succeeds, is cached as `notPermitted`, or fails on its own. A hard failure never overwrites the previous cache file.

```mermaid
flowchart TD
    Start["az-Sync-AzResources"] --> Ctx["Get-AzResourcesAccountContext<br/>(tenant, user, object id)"]
    Ctx -->|null| NotLoggedIn["'Run az login' — nothing written"]
    Ctx --> Check{"Test-AzResourcesSyncContext"}
    Check -->|"expired / revoked login<br/>(AADSTS700082 / 50173 / 50132 / 50133)"| Stop["print reason — nothing written"]
    Check -->|ok| Dir["Get-AzResourcesCacheDir<br/>(GUID-validated tenant id)"]
    Dir --> Subs{"roles or identities<br/>in the tile set?"}
    Subs -->|yes| ListSubs["Get-AzResourcesSubscriptions<br/>(this tenant only)"]
    Subs -->|no| Loop
    ListSubs --> Loop["foreach tile"]

    Loop --> Fetch["Update-AzResourcesTile<br/>→ Invoke-AzResourcesTileFetch"]

    Fetch --> RolesT["roles: role assignment list<br/>--assignee me --include-groups --all<br/>per subscription"]
    Fetch --> GroupsT["groups: Graph me/transitiveMemberOf<br/>+ me/ownedObjects"]
    Fetch --> AppsT["apps: ad app/sp list --show-mine<br/>(+ app list --all, sp list --all filtered<br/>to this tenant, with -AllApps)"]
    Fetch --> IdsT["identities: identity list + resource list<br/>+ tenant role index, per subscription"]

    RolesT --> Classify
    GroupsT --> Classify
    AppsT --> Classify
    IdsT --> Classify

    Classify{"call tally<br/>(Get-AzResourcesTallyTileResult)"}
    Classify -->|all calls ok| WriteOk["state = ok<br/>records from field allow-lists<br/>+ syncedAs"]
    Classify -->|"some calls denied or failed"| WritePartial["state = ok<br/>+ 'Partial: N of M …' note"]
    Classify -->|"every call denied<br/>(AuthorizationFailed / 403 /<br/>Authorization_RequestDenied /<br/>Insufficient privileges / consent AADSTS65001),<br/>or SP / MSI login for groups / apps"| WriteNp["state = notPermitted<br/>+ explanation message"]
    Classify -->|"no call succeeded<br/>and one failed"| Keep["throw → previous cache kept<br/>tile reported failed, others continue"]

    WriteOk --> File["Write-LocalViewerTileCache<br/>&lt;tenantId&gt;/&lt;tile&gt;.json"]
    WritePartial --> File
    WriteNp --> File
```

---

## 3. `az-Start-AzResourceViewer` — request routing

`Start-LocalViewerServer` binds only `127.0.0.1:<port>`. Every response, including errors, goes through `Add-LocalViewerSecurityHeaders`, which adds the strict CSP (`default-src 'self'`, no `unsafe-inline`, `frame-ancestors 'none'`), `nosniff`, `no-referrer` and `X-Frame-Options: DENY`.

```mermaid
flowchart TD
    Req["HttpListener request<br/>(127.0.0.1 only; Host must match prefix)"] --> Front["Invoke-AzResourcesViewerRequest"]

    Front -->|"/api/context"| CtxM{"GET?"}
    CtxM -->|yes| CtxOk["200 { tenantId }"]
    CtxM -->|no| E405a["405"]

    Front -->|"/api/tiles/..."| Route["Get-AzResourcesViewerTileRoute"]
    Route --> Known{"known tile?"}
    Known -->|no| E404["404 unknown tile"]
    Known -->|"GET /api/tiles/&lt;name&gt;"| Read["Read-AzResourcesTileModel<br/>(cheap cache read)"]
    Read -->|cache present| R200["200 tile JSON + age"]
    Read -->|no cache| R404["404 'run az-Sync-AzResources'"]

    Known -->|"/api/tiles/&lt;name&gt;/refresh"| Post{"POST?"}
    Post -->|no| E405b["405"]
    Post -->|yes| Guard{"Get-LocalViewerStateChangeRejection<br/>Content-Type application/json<br/>+ same-origin"}
    Guard -->|rejected| E4xx["403 / 415"]
    Guard -->|ok| Refresh["Invoke-AzResourcesViewerRefresh<br/>(see diagram 4)"]

    Front -->|anything else| Static["Invoke-LocalViewerStaticRequest<br/>azure-viewer/ assets"]

    Front -.->|unhandled exception| E500["generic 500<br/>(detail only in console)"]
```

---

## 4. Per-tile refresh from the browser

The tenant guard stops a refresh from writing another tenant's data into this tenant's cache. `az` error text stays in the server console.

```mermaid
sequenceDiagram
    actor User
    participant Page as azure-viewer/app.js
    participant Live as aria-live region
    participant Srv as azresources_viewer.ps1
    participant Az as az CLI
    participant Disk as tile cache file

    User->>Page: Enter / click a tile's refresh button
    Page->>Page: aria-disabled="true" (focus stays on the button), spinner
    Page->>Live: "Refreshing {tile}…"
    Page->>Srv: POST /api/tiles/{tile}/refresh (application/json)
    Srv->>Srv: Get-AzResourcesViewerRefreshContext<br/>(live az account must match served tenant)
    alt az logged out or on another tenant
        Srv-->>Page: 409 "run az login and pick this tenant"
    else same tenant
        Srv->>Az: Update-AzResourcesTile (that tile's calls only;<br/>apps keeps its cached owned / all scope)
        alt az call failed
            Srv-->>Page: 502 generic message (old cache kept)
        else ok / notPermitted
            Az-->>Srv: records
            Srv->>Disk: Write-LocalViewerTileCache
            Srv->>Disk: Read-AzResourcesTileModel
            Srv-->>Page: 200 fresh tile JSON
        end
    end
    Page->>Page: repaint tile (textContent / setAttribute only)
    Page->>Live: "Refreshed {tile} — cached just now." / "Couldn't refresh {tile}: <reason>"
```

---

## How to render

GitHub renders these mermaid blocks inline. In VS Code, use a Markdown preview with mermaid support (for example the *Markdown Preview Mermaid Support* extension).
