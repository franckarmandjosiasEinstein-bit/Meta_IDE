/home/user/seia_ide/
├── lib/
│   ├── main.dart                          # Point d'entrée avec démo
│   ├── models/
│   │   ├── contract.dart                  # SecurityAlert
│   │   ├── diagram_models.dart            # DiagramPart, DiagramConnection
│   │   └── component_catalog.dart         # ComponentCatalog, Component
│   ├── utils/
│   │   ├── component_pins.dart            # ✅ CORRIGÉ (tous les const ajoutés)
│   │   └── layout_engine.dart              # ✅ CORRIGÉ (pas de const inutile)
│   └── widgets/
│       └── schematic_viewer.dart          # ✅ CORRIGÉ (imports + rotation resistor)
├── assets/
│   └── components/
│       ├── *.svg (10 fichiers)             # ✅ SANS fond blanc
│       └── components_catalog.json
└── pubspec.yaml                           # ✅ Tous les assets déclarés