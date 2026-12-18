# Graph Report - Point-Of-sale-  (2026-12-18)

## Corpus Check
- 85 files · ~69,156 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 23 file(s) not represented in the graph (top: .xml 11, (none) 6, .properties 2)
- WARNING: 23 of 108 files seen (21%) have no supported extractor and are missing from this graph entirely. It may look complete while representing only part of the codebase.

## Summary
- 562 nodes · 1911 edges · 27 communities (12 shown, 15 thin omitted)
- Extraction: 99% EXTRACTED · 1% INFERRED · 0% AMBIGUOUS · INFERRED: 26 edges (avg confidence: 0.86)
- Token cost: 89,431 input · 0 output

## Community Hubs (Navigation)
- Web Pages & Supabase API
- Android Bluetooth Plugin
- Firebase Auth & Session
- ZXing Camera Capture
- Architecture & Docs
- Bluetooth Receipt Printing
- Cashier Screen
- APK Build Workflow
- API Client & Config
- Daily Menu Pages
- ZXing Decoder Core
- Android Package Manifest
- ZXing Luminance Source
- Android Example Tests
- ZXing SVG Writer
- ZXing SVG Renderer
- Android Main Activity
- DB Test Runner
- Dashboard Feature
- Expenses Feature

## God Nodes (most connected - your core abstractions)
1. `esc()` - 93 edges
2. `rpc()` - 67 edges
3. `$$` - 63 edges
4. `icon()` - 60 edges
5. `ui` - 49 edges
6. `render()` - 46 edges
7. `setBusy()` - 39 edges
8. `emptyBlock()` - 38 edges
9. `render()` - 36 edges
10. `options()` - 35 edges

## Surprising Connections (you probably didn't know these)
- `POS App Shell (web/index.html)` --implements--> `POS System`  [INFERRED]
  web/index.html → README.md
- `Public Menu Page (web/menu.html)` --implements--> `Today's Menu (public shareable link)`  [INFERRED]
  web/menu.html → README.md
- `Root index.html GitHub Pages redirect` --references--> `POS App Shell (web/index.html)`  [INFERRED]
  index.html → web/index.html
- `loadAllProducts()` --calls--> `rpc()`  [EXTRACTED]
  web/js/pages/menu.js → web/js/api.js
- `boot()` --calls--> `rpc()`  [EXTRACTED]
  web/js/main.js → web/js/api.js

## Import Cycles
- None detected.

## Hyperedges (group relationships)
- **Firebase token to Supabase RLS security flow** — readme_firebase_authentication, readme_third_party_auth_firebase, readme_supabase_postgresql, readme_database_enforced_security [EXTRACTED 1.00]
- **Atomic sale/refund/stock transaction pattern** — readme_transactional_db_functions, readme_cashier, readme_stock_inventory, readme_revenue_sales [INFERRED 0.85]
- **Static HTML entry pages loading ES module apps** — index_github_pages_redirect, web_index_app_shell, web_menu_public_menu_page [INFERRED 0.75]

## Communities (27 total, 15 thin omitted)

### Community 0 - "Web Pages & Supabase API"
Cohesion: 0.12
Nodes (97): headers(), rpc(), uploadImage(), niceStep(), renderLineChart(), changePassword(), createStaffAccount(), pageHead() (+89 more)

### Community 1 - "Android Bluetooth Plugin"
Cohesion: 0.07
Nodes (3): PosBluetoothPlugin, BroadcastReceiver, PosDevicePlugin

### Community 2 - "Firebase Auth & Session"
Cohesion: 0.09
Nodes (43): auth, firebaseMessage(), setRemember(), allowedNav(), BOTTOM, brand(), cashierOnly(), homePath() (+35 more)

### Community 4 - "Architecture & Docs"
Cohesion: 0.06
Nodes (36): Root index.html GitHub Pages redirect, Android App (Capacitor APK), Bluetooth Receipt Printer (ESC/POS, BLE), Build Android APK workflow, Camera Barcode Scanner (BarcodeDetector / ZXing), Cashier Screen, web/js/config.js (public Firebase/Supabase settings), Database Test Suite (run_db_tests.sh) (+28 more)

### Community 5 - "Bluetooth Receipt Printing"
Cohesion: 0.16
Nodes (33): amount(), ascii(), attach(), bluetoothSupported(), choosePrinter(), forgetPrinter(), isConnected(), nativeBluetooth (+25 more)

### Community 6 - "Cashier Screen"
Cohesion: 0.13
Nodes (32): METHODS, render(), addProduct(), cartProblem(), loadCategories(), loadProducts(), lookup(), openPayment() (+24 more)

### Community 7 - "APK Build Workflow"
Cohesion: 0.06
Nodes (32): defaults, runs-on, steps, concurrency, cancel-in-progress, group, run, GH_TOKEN (+24 more)

### Community 8 - "API Client & Config"
Cohesion: 0.11
Nodes (23): ApiError, EXT, FRIENDLY, parseError(), setSessionErrorHandler(), API_URL, AUTH_EMULATOR, firebaseConfig (+15 more)

### Community 9 - "Daily Menu Pages"
Cohesion: 0.23
Nodes (22): copyText(), menuUrl(), publicBase(), render(), bind(), changeDate(), chosen(), dayLabel() (+14 more)

### Community 10 - "ZXing Decoder Core"
Cohesion: 0.20
Nodes (10): a(), e(), ii(), n(), oi(), s(), t(), u() (+2 more)

### Community 11 - "Android Package Manifest"
Cohesion: 0.15
Nodes (15): dependencies, @capacitor/android@7.6.10, @capacitor/core@7.6.10, description, devDependencies, @capacitor/cli@7.6.10, name, private (+7 more)

### Community 18 - "DB Test Runner"
Cohesion: 0.67
Nodes (3): PGPASSWORD, run_super(), run_db_tests.sh script

## Knowledge Gaps
- **12 isolated node(s):** `PGPASSWORD`, `supabase/reset.sql`, `supabase/scripts/reset_initial_setup.sql`, `Static Hosting Deployment (Netlify/Vercel/GitHub Pages/Firebase Hosting)`, `Build Android APK workflow` (+7 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 146 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **15 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `esc()` connect `Web Pages & Supabase API` to `Firebase Auth & Session`, `Bluetooth Receipt Printing`, `Cashier Screen`, `Daily Menu Pages`?**
  _High betweenness centrality (0.038) - this node is a cross-community bridge._
- **What connects `PGPASSWORD`, `supabase/reset.sql`, `supabase/scripts/reset_initial_setup.sql` to the rest of the system?**
  _12 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Web Pages & Supabase API` be split into smaller, more focused modules?**
  _Cohesion score 0.12362637362637363 - nodes in this community are weakly interconnected._
- **Why does `$$` connect `Web Pages & Supabase API` to `Firebase Auth & Session`, `Bluetooth Receipt Printing`, `Cashier Screen`, `Daily Menu Pages`?**
  _High betweenness centrality (0.031) - this node is a cross-community bridge._
- **Should `Android Bluetooth Plugin` be split into smaller, more focused modules?**
  _Cohesion score 0.06648575305291723 - nodes in this community are weakly interconnected._
- **Why does `rpc()` connect `Web Pages & Supabase API` to `Firebase Auth & Session`, `Bluetooth Receipt Printing`, `Cashier Screen`, `API Client & Config`, `Daily Menu Pages`?**
  _High betweenness centrality (0.028) - this node is a cross-community bridge._
- **Should `Firebase Auth & Session` be split into smaller, more focused modules?**
  _Cohesion score 0.09225589225589226 - nodes in this community are weakly interconnected._