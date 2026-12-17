# PDF Studio (`pdf_creator` v2.0)

A modern Material 3 cross-platform Flutter application to create, design, merge, watermark, encrypt, and manage PDF documents offline.

## Highlights

- **Mixed Document Studio**: Combine headings (`H1`–`H3`), rich paragraphs, bullet/numbered/checklist blocks, gallery & camera photos, data tables, vector QR codes & barcodes, callout banners, key–value metadata cards, dividers, and page breaks in a drag-and-drop reorderable canvas.
- **Page & Export Controls**:
  - Paper sizes: `A4`, `US Letter`, `US Legal`, `A5` in **Portrait** or **Landscape**
  - Custom page margins (`0–72 pt`), accent color palettes, page borders, running headers/footers, and `Page X of Y` numbering
  - Bundled offline fonts (`Open Sans`, `Arvo Serif`, `Helvetica`, `Times`, `Courier`)
  - Image compression presets (`Compact`, `Balanced`, `High Quality`, `Original`)
  - Built-in diagonal text/image watermarks and direct **AES-256** password encryption on export
- **Templates & Quick Creators**:
  - **Professional Invoice** (dynamic line items, tax/discount calculation, payment QR)
  - **Payment Receipt**, **Modern Resume / CV**, and **Meeting & Project Report**
  - **Images to PDF** (`1/page`, `2-Up`, `4-Grid`, rotation, captions)
  - **QR & Barcode Sheet Creator** (`QR Code`, `Code 128`, `EAN-13`, `PDF417` as full-page posters or `2×2` / `2×3` / `3×4` sticker sheets)
- **PDF Power Tools Suite**:
  - **Merge PDFs** (combine 2+ PDFs in custom drag-and-drop order)
  - **Organize Pages** (visual page thumbnails, rotate 90°, delete/split, reorder)
  - **Stamp Watermark** (diagonal or centered text/logo stamps across existing PDFs)
  - **Password Protect & Unlock** (AES-256 open & permission passwords, or unlock copies)
  - **Extract Text** (extract selectable text page-by-page and send directly to Document Studio)
- **Material 3 Library & In-App PDF Viewer**:
  - Light, Dark, and System themes + responsive mobile `NavigationBar` / tablet & desktop `NavigationRail`
  - First-page PDF thumbnail previews, search, favorites filter, sorting, rename, duplicate, batch share, and interactive zoom/print preview

## Architecture

Organized into clean Domain, Data, and Presentation (MVVM) layers:

```text
lib/
├── domain/models/       # Sealed DocumentBlock hierarchy, PdfPageConfig, Templates, SavedPdfDocument
├── data/
│   ├── services/        # PdfGeneratorService, PdfToolsService, PdfStorageService, ImageCompressionService
│   └── repositories/    # DocumentRepository (files + SharedPreferences)
└── ui/
    ├── core/            # Material 3 Light/Dark themes & reusable sheets/dialogs/thumbnails
    ├── view_models/     # AppSettingsViewModel, StudioViewModel, LibraryViewModel
    └── features/        # Shell, Home, Studio, Quick Creators, Templates, PDF Tools, Library & Viewer
```

## Development

```bash
flutter pub get
dart analyze
flutter test
flutter run
```
