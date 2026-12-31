#!/usr/bin/env python3
"""
Declarative generator for DevLook's Info.plist files (with full UTI tables)
and DevLook.xcodeproj / shared Xcode scheme.

Run from repository root:
    python3 scripts/generate_project.py
"""

from __future__ import annotations

import hashlib
import json
import os
import plistlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FORMATS_PATH = ROOT / "Config" / "formats.json"
SUPPORTED_LOCALIZATIONS = [
    "en",
    "zh-Hans",
    "zh-Hant",
    "ja",
    "ko",
    "de",
    "fr",
    "es",
]


def pbx_id(key: str) -> str:
    """Deterministic 24-hex-char Xcode object identifier."""
    return hashlib.sha1(f"devlook::{key}".encode("utf-8")).hexdigest()[:24].upper()


def q(val: str) -> str:
    """Quote an OpenStep plist string when necessary."""
    safe = set("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_./$")
    if val and all(ch in safe for ch in val) and not val.startswith("//"):
        return val
    escaped = val.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")
    return f'"{escaped}"'


def build_wrapper_utis(wrapper_exts: list[str]) -> list[dict]:
    items = []
    for ext in wrapper_exts:
        items.append(
            {
                "UTTypeIdentifier": f"com.devlook.wrapper.{ext}",
                "UTTypeDescription": f"DevLook Wrapper (.{ext})",
                "UTTypeConformsTo": ["public.data"],
                "UTTypeTagSpecification": {
                    "public.filename-extension": [ext],
                },
            }
        )
    return items


def build_imported_code_utis(imported_types: list[dict]) -> list[dict]:
    items = []
    for entry in imported_types:
        items.append(
            {
                "UTTypeIdentifier": entry["uti"],
                "UTTypeDescription": entry["description"],
                "UTTypeConformsTo": entry["conformsTo"],
                "UTTypeTagSpecification": {
                    "public.filename-extension": entry["extensions"],
                },
            }
        )
    return items


def build_markdown_uti(md_entry: dict) -> dict:
    return {
        "UTTypeIdentifier": md_entry["uti"],
        "UTTypeDescription": md_entry["description"],
        "UTTypeConformsTo": md_entry["conformsTo"],
        "UTTypeTagSpecification": {
            "public.filename-extension": md_entry["extensions"],
            "public.mime-type": ["text/markdown", "text/x-markdown"],
        },
    }


def write_plist(path: Path, payload: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("wb") as fp:
        plistlib.dump(payload, fp, fmt=plistlib.FMT_XML, sort_keys=False)


def generate_info_plists() -> None:
    cfg = json.loads(FORMATS_PATH.read_text(encoding="utf-8"))
    wrapper_utis = build_wrapper_utis(cfg["wrapperExtensions"])
    code_utis = build_imported_code_utis(cfg["importedCodeTypes"])
    md_uti = build_markdown_uti(cfg["markdownType"])

    all_imported_utis = [md_uti] + code_utis + wrapper_utis

    # 1. Host App Info.plist
    app_plist = {
        "CFBundleDevelopmentRegion": "$(DEVELOPMENT_LANGUAGE)",
        "CFBundleDisplayName": "DevLook",
        "CFBundleExecutable": "$(EXECUTABLE_NAME)",
        "CFBundleIconFile": "",
        "CFBundleIconName": "AppIcon",
        "CFBundleIdentifier": "$(PRODUCT_BUNDLE_IDENTIFIER)",
        "CFBundleInfoDictionaryVersion": "6.0",
        "CFBundleLocalizations": SUPPORTED_LOCALIZATIONS,
        "CFBundleName": "$(PRODUCT_NAME)",
        "CFBundlePackageType": "$(PRODUCT_BUNDLE_PACKAGE_TYPE)",
        "CFBundleShortVersionString": "1.1.0",
        "CFBundleVersion": "2",
        "LSApplicationCategoryType": "public.app-category.developer-tools",
        "LSMinimumSystemVersion": "$(MACOSX_DEPLOYMENT_TARGET)",
        "NSHighResolutionCapable": True,
        "NSHumanReadableCopyright": "Copyright © 2026 DevLook Contributors. MIT License.",
        "UTImportedTypeDeclarations": all_imported_utis,
    }
    write_plist(ROOT / "App" / "Info.plist", app_plist)

    # 2. CodePreviewExtension Info.plist
    code_supported_types: list[str] = []
    for uti in cfg["systemCodeUTIs"]:
        if uti not in code_supported_types:
            code_supported_types.append(uti)
    for item in code_utis + wrapper_utis:
        uid = item["UTTypeIdentifier"]
        if uid not in code_supported_types:
            code_supported_types.append(uid)

    code_ext_plist = {
        "CFBundleDevelopmentRegion": "$(DEVELOPMENT_LANGUAGE)",
        "CFBundleDisplayName": "DevLook — Code & Dotfiles",
        "CFBundleExecutable": "$(EXECUTABLE_NAME)",
        "CFBundleIdentifier": "$(PRODUCT_BUNDLE_IDENTIFIER)",
        "CFBundleInfoDictionaryVersion": "6.0",
        "CFBundleLocalizations": SUPPORTED_LOCALIZATIONS,
        "CFBundleName": "$(PRODUCT_NAME)",
        "CFBundlePackageType": "$(PRODUCT_BUNDLE_PACKAGE_TYPE)",
        "CFBundleShortVersionString": "1.1.0",
        "CFBundleVersion": "2",
        "LSMinimumSystemVersion": "$(MACOSX_DEPLOYMENT_TARGET)",
        "NSExtension": {
            "NSExtensionAttributes": {
                "QLIsDataBasedPreview": False,
                "QLSupportedContentTypes": code_supported_types,
                "QLSupportsSearchableItems": False,
            },
            "NSExtensionPointIdentifier": "com.apple.quicklook.preview",
            "NSExtensionPrincipalClass": "$(PRODUCT_MODULE_NAME).PreviewViewController",
        },
        "UTImportedTypeDeclarations": code_utis + wrapper_utis,
    }
    write_plist(ROOT / "Extensions" / "CodePreviewExtension" / "Info.plist", code_ext_plist)

    # 3. MarkdownPreviewExtension Info.plist
    # Include common third-party Markdown UTIs (Typora, iA Writer, Xcode, Vim)
    # so DevLook matches even when those editors claim ownership of .md files.
    md_supported_types = [
        md_uti["UTTypeIdentifier"],
        "io.typora.markdown",
        "com.typora.markdown",
        "abnerworks.typora.markdown",
        "net.ia.markdown",
        "com.apple.dt.document.markdown",
        "org.vim.markdown-file",
        "public.markdown",
        "com.unknown.md",
    ]
    md_ext_plist = {
        "CFBundleDevelopmentRegion": "$(DEVELOPMENT_LANGUAGE)",
        "CFBundleDisplayName": "DevLook — Markdown",
        "CFBundleExecutable": "$(EXECUTABLE_NAME)",
        "CFBundleIdentifier": "$(PRODUCT_BUNDLE_IDENTIFIER)",
        "CFBundleInfoDictionaryVersion": "6.0",
        "CFBundleLocalizations": SUPPORTED_LOCALIZATIONS,
        "CFBundleName": "$(PRODUCT_NAME)",
        "CFBundlePackageType": "$(PRODUCT_BUNDLE_PACKAGE_TYPE)",
        "CFBundleShortVersionString": "1.1.0",
        "CFBundleVersion": "2",
        "LSMinimumSystemVersion": "$(MACOSX_DEPLOYMENT_TARGET)",
        "NSExtension": {
            "NSExtensionAttributes": {
                "QLIsDataBasedPreview": False,
                "QLSupportedContentTypes": md_supported_types,
                "QLSupportsSearchableItems": False,
            },
            "NSExtensionPointIdentifier": "com.apple.quicklook.preview",
            "NSExtensionPrincipalClass": "$(PRODUCT_MODULE_NAME).PreviewViewController",
        },
        "UTImportedTypeDeclarations": [md_uti],
    }
    write_plist(ROOT / "Extensions" / "MarkdownPreviewExtension" / "Info.plist", md_ext_plist)


def collect_target_files(folder: Path) -> tuple[list[Path], list[Path], list[Path]]:
    """Return (swift_sources, resources, config_files) relative to folder."""
    sources: list[Path] = []
    resources: list[Path] = []
    configs: list[Path] = []

    for entry in sorted(folder.rglob("*")):
        rel = entry.relative_to(folder)
        # Skip files nested inside .xcassets bundles; only keep the .xcassets root dir
        if any(part.endswith(".xcassets") for part in rel.parts[:-1]):
            continue
        if entry.is_dir():
            if entry.name.endswith(".xcassets"):
                resources.append(rel)
            continue
        if entry.name.startswith("."):
            continue
        if entry.suffix == ".swift":
            sources.append(rel)
        elif entry.suffix == ".xcstrings":
            resources.append(rel)
        elif entry.name == "Info.plist" or entry.suffix == ".entitlements":
            configs.append(rel)

    return sources, resources, configs


def file_type_for(path: Path) -> str:
    if path.suffix == ".swift":
        return "sourcecode.swift"
    if path.name.endswith(".xcassets"):
        return "folder.assetcatalog"
    if path.suffix == ".xcstrings":
        return "text.json.xcstrings"
    if path.suffix == ".plist":
        return "text.plist.xml"
    if path.suffix == ".entitlements":
        return "text.plist.entitlements"
    return "text"


def generate_xcodeproj() -> None:
    targets_spec = [
        {
            "name": "DevLook",
            "folder": "App",
            "product_name": "DevLook.app",
            "product_type": "com.apple.product-type.application",
            "explicit_file_type": "wrapper.application",
            "bundle_id": "com.devlook.app",
            "infoplist": "App/Info.plist",
            "entitlements": "App/DevLook.entitlements",
            "is_extension": False,
        },
        {
            "name": "CodePreviewExtension",
            "folder": "Extensions/CodePreviewExtension",
            "product_name": "CodePreviewExtension.appex",
            "product_type": "com.apple.product-type.app-extension",
            "explicit_file_type": "wrapper.app-extension",
            "bundle_id": "com.devlook.app.CodePreviewExtension",
            "infoplist": "Extensions/CodePreviewExtension/Info.plist",
            "entitlements": "Extensions/CodePreviewExtension/CodePreviewExtension.entitlements",
            "is_extension": True,
        },
        {
            "name": "MarkdownPreviewExtension",
            "folder": "Extensions/MarkdownPreviewExtension",
            "product_name": "MarkdownPreviewExtension.appex",
            "product_type": "com.apple.product-type.app-extension",
            "explicit_file_type": "wrapper.app-extension",
            "bundle_id": "com.devlook.app.MarkdownPreviewExtension",
            "infoplist": "Extensions/MarkdownPreviewExtension/Info.plist",
            "entitlements": "Extensions/MarkdownPreviewExtension/MarkdownPreviewExtension.entitlements",
            "is_extension": True,
        },
    ]

    file_refs: list[tuple[str, str, str, str]] = []  # (id, comment, fileType, full_rel_path)
    build_files: list[tuple[str, str, str, str]] = []  # (id, comment, ref_key, ref_id_and_extra)
    groups: list[tuple[str, str, list[str], str | None]] = []

    # Quartz framework reference for QuickLook extensions
    quartz_ref_id = pbx_id("framework::Quartz.framework")

    local_pkg_id = pbx_id("package::DevLookCore")
    local_pkg_fileref_id = pbx_id("fileref::Packages/DevLookCore")

    product_ref_ids: dict[str, str] = {}
    target_ids: dict[str, str] = {}
    pkg_dep_ids: dict[str, str] = {}
    target_build_phases: dict[str, list[str]] = {}
    sources_phases: list[tuple[str, str, list[str]]] = []
    resources_phases: list[tuple[str, str, list[str]]] = []
    frameworks_phases: list[tuple[str, str, list[str]]] = []
    copy_phases: list[tuple[str, str, int, list[str]]] = []

    top_group_children: list[str] = [local_pkg_fileref_id]

    for spec in targets_spec:
        tname = spec["name"]
        folder = ROOT / spec["folder"]
        target_ids[tname] = pbx_id(f"target::{tname}")
        prod_id = pbx_id(f"product::{tname}")
        product_ref_ids[tname] = prod_id

        sources, resources, configs = collect_target_files(folder)

        group_children: list[str] = []
        src_build_ids: list[str] = []
        res_build_ids: list[str] = []

        for rel in sources:
            full_rel = f"{spec['folder']}/{rel.as_posix()}"
            fref = pbx_id(f"fileref::{full_rel}")
            file_refs.append((fref, rel.name, file_type_for(rel), full_rel))
            group_children.append(fref)
            bf_id = pbx_id(f"buildfile::{tname}::{full_rel}")
            build_files.append((bf_id, f"{rel.name} in Sources", "fileRef", f"{fref} /* {rel.name} */;"))
            src_build_ids.append(bf_id)

        for rel in resources:
            full_rel = f"{spec['folder']}/{rel.as_posix()}"
            fref = pbx_id(f"fileref::{full_rel}")
            file_refs.append((fref, rel.name, file_type_for(rel), full_rel))
            group_children.append(fref)
            bf_id = pbx_id(f"buildfile::{tname}::{full_rel}")
            build_files.append((bf_id, f"{rel.name} in Resources", "fileRef", f"{fref} /* {rel.name} */;"))
            res_build_ids.append(bf_id)

        for rel in configs:
            full_rel = f"{spec['folder']}/{rel.as_posix()}"
            fref = pbx_id(f"fileref::{full_rel}")
            file_refs.append((fref, rel.name, file_type_for(rel), full_rel))
            group_children.append(fref)

        grp_id = pbx_id(f"group::{tname}")
        groups.append((grp_id, tname, group_children, None))
        top_group_children.append(grp_id)

        # Package product dependency for DevLookCore
        pdep_id = pbx_id(f"pkgdep::{tname}::DevLookCore")
        pkg_dep_ids[tname] = pdep_id
        pkg_bf_id = pbx_id(f"buildfile::{tname}::DevLookCore")
        build_files.append((pkg_bf_id, "DevLookCore in Frameworks", "productRef", f"{pdep_id} /* DevLookCore */;"))
        fw_build_ids = [pkg_bf_id]

        if spec["is_extension"]:
            q_bf_id = pbx_id(f"buildfile::{tname}::Quartz.framework")
            build_files.append(
                (q_bf_id, "Quartz.framework in Frameworks", "fileRef", f"{quartz_ref_id} /* Quartz.framework */;")
            )
            fw_build_ids.append(q_bf_id)

        src_phase_id = pbx_id(f"phase::sources::{tname}")
        fw_phase_id = pbx_id(f"phase::frameworks::{tname}")
        res_phase_id = pbx_id(f"phase::resources::{tname}")

        sources_phases.append((src_phase_id, tname, src_build_ids))
        frameworks_phases.append((fw_phase_id, tname, fw_build_ids))
        resources_phases.append((res_phase_id, tname, res_build_ids))

        phases = [src_phase_id, fw_phase_id, res_phase_id]
        target_build_phases[tname] = phases

    # Embed App Extensions phase for DevLook host app
    embed_bf_ids: list[str] = []
    for ext_name in ("CodePreviewExtension", "MarkdownPreviewExtension"):
        prod_id = product_ref_ids[ext_name]
        bf_id = pbx_id(f"buildfile::embed::{ext_name}")
        build_files.append(
            (
                bf_id,
                f"{ext_name}.appex in Embed App Extensions",
                "fileRef",
                f"{prod_id} /* {ext_name}.appex */; settings = {{ATTRIBUTES = (RemoveHeadersOnCopy, ); }};",
            )
        )
        embed_bf_ids.append(bf_id)

    embed_phase_id = pbx_id("phase::embed_extensions::DevLook")
    copy_phases.append((embed_phase_id, "Embed App Extensions", 13, embed_bf_ids))
    target_build_phases["DevLook"].append(embed_phase_id)

    # Embed Dynamic Package Frameworks phase (dstSubfolderSpec = 10 -> Contents/Frameworks)
    # Only embedded once in DevLook.app; both .appex targets load it via @executable_path/../../../../Frameworks!
    app_pdep_id = pkg_dep_ids["DevLook"]
    embed_fw_bf_id = pbx_id("buildfile::embed_fw::DevLookCore")
    build_files.append(
        (
            embed_fw_bf_id,
            "DevLookCore in Embed Frameworks",
            "productRef",
            f"{app_pdep_id} /* DevLookCore */; settings = {{ATTRIBUTES = (CodeSignOnCopy, ); }};",
        )
    )
    embed_fw_phase_id = pbx_id("phase::embed_frameworks::DevLook")
    copy_phases.append((embed_fw_phase_id, "Embed Frameworks", 10, [embed_fw_bf_id]))
    target_build_phases["DevLook"].append(embed_fw_phase_id)

    products_group_id = pbx_id("group::Products")
    frameworks_group_id = pbx_id("group::Frameworks")
    main_group_id = pbx_id("group::Main")
    project_id = pbx_id("project::DevLook")

    groups.append(
        (
            products_group_id,
            "Products",
            [product_ref_ids[s["name"]] for s in targets_spec],
            None,
        )
    )
    groups.append((frameworks_group_id, "Frameworks", [quartz_ref_id], None))
    top_group_children.extend([frameworks_group_id, products_group_id])
    groups.append((main_group_id, "Main", top_group_children, None))

    # Target dependencies (DevLook -> both extensions)
    dep_items: list[tuple[str, str, str, str]] = []
    for ext_name in ("CodePreviewExtension", "MarkdownPreviewExtension"):
        proxy_id = pbx_id(f"proxy::{ext_name}")
        dep_id = pbx_id(f"targetdep::{ext_name}")
        dep_items.append((dep_id, proxy_id, ext_name, target_ids[ext_name]))

    # Build configurations
    proj_debug_id = pbx_id("cfg::project::Debug")
    proj_release_id = pbx_id("cfg::project::Release")
    proj_cfg_list_id = pbx_id("cfglist::project")

    target_cfg_lists: dict[str, tuple[str, str, str]] = {}
    for spec in targets_spec:
        tname = spec["name"]
        target_cfg_lists[tname] = (
            pbx_id(f"cfglist::{tname}"),
            pbx_id(f"cfg::{tname}::Debug"),
            pbx_id(f"cfg::{tname}::Release"),
        )

    lines: list[str] = [
        "// !$*UTF8*$!",
        "{",
        "\tarchiveVersion = 1;",
        "\tclasses = {",
        "\t};",
        "\tobjectVersion = 56;",
        "\tobjects = {",
        "",
        "/* Begin PBXBuildFile section */",
    ]
    for bf_id, comment, key, tail in build_files:
        lines.append(f"\t\t{bf_id} /* {comment} */ = {{isa = PBXBuildFile; {key} = {tail} }};")
    lines.append("/* End PBXBuildFile section */")
    lines.append("")

    lines.append("/* Begin PBXContainerItemProxy section */")
    for _, proxy_id, ext_name, ext_tid in dep_items:
        lines.extend(
            [
                f"\t\t{proxy_id} /* PBXContainerItemProxy */ = {{",
                "\t\t\tisa = PBXContainerItemProxy;",
                f"\t\t\tcontainerPortal = {project_id} /* Project object */;",
                "\t\t\tproxyType = 1;",
                f"\t\t\tremoteGlobalIDString = {ext_tid};",
                f"\t\t\tremoteInfo = {q(ext_name)};",
                "\t\t};",
            ]
        )
    lines.append("/* End PBXContainerItemProxy section */")
    lines.append("")

    lines.append("/* Begin PBXCopyFilesBuildPhase section */")
    for cp_id, cp_name, subfolder_spec, bf_list in copy_phases:
        lines.extend(
            [
                f"\t\t{cp_id} /* {cp_name} */ = {{",
                "\t\t\tisa = PBXCopyFilesBuildPhase;",
                "\t\t\tbuildActionMask = 2147483647;",
                '\t\t\tdstPath = "";',
                f"\t\t\tdstSubfolderSpec = {subfolder_spec};",
                "\t\t\tfiles = (",
            ]
        )
        for bf in bf_list:
            lines.append(f"\t\t\t\t{bf},")
        lines.extend(
            [
                "\t\t\t);",
                f"\t\t\tname = {q(cp_name)};",
                "\t\t\trunOnlyForDeploymentPostprocessing = 0;",
                "\t\t};",
            ]
        )
    lines.append("/* End PBXCopyFilesBuildPhase section */")
    lines.append("")

    lines.append("/* Begin PBXFileReference section */")
    lines.append(
        f'\t\t{local_pkg_fileref_id} /* DevLookCore */ = {{isa = PBXFileReference; lastKnownFileType = wrapper; name = DevLookCore; path = Packages/DevLookCore; sourceTree = "<group>"; }};'
    )
    lines.append(
        f'\t\t{quartz_ref_id} /* Quartz.framework */ = {{isa = PBXFileReference; lastKnownFileType = wrapper.framework; name = Quartz.framework; path = System/Library/Frameworks/Quartz.framework; sourceTree = SDKROOT; }};'
    )
    for spec in targets_spec:
        pid = product_ref_ids[spec["name"]]
        pname = spec["product_name"]
        lines.append(
            f"\t\t{pid} /* {pname} */ = {{isa = PBXFileReference; explicitFileType = {q(spec['explicit_file_type'])}; includeInIndex = 0; path = {q(pname)}; sourceTree = BUILT_PRODUCTS_DIR; }};"
        )
    for fref, name, ftype, full_rel in file_refs:
        lines.append(
            f'\t\t{fref} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = {q(ftype)}; name = {q(name)}; path = {q(full_rel)}; sourceTree = "<group>"; }};'
        )
    lines.append("/* End PBXFileReference section */")
    lines.append("")

    lines.append("/* Begin PBXFrameworksBuildPhase section */")
    for ph_id, tname, bf_list in frameworks_phases:
        lines.extend(
            [
                f"\t\t{ph_id} /* Frameworks */ = {{",
                "\t\t\tisa = PBXFrameworksBuildPhase;",
                "\t\t\tbuildActionMask = 2147483647;",
                "\t\t\tfiles = (",
            ]
        )
        for bf in bf_list:
            lines.append(f"\t\t\t\t{bf},")
        lines.extend(
            [
                "\t\t\t);",
                "\t\t\trunOnlyForDeploymentPostprocessing = 0;",
                "\t\t};",
            ]
        )
    lines.append("/* End PBXFrameworksBuildPhase section */")
    lines.append("")

    lines.append("/* Begin PBXGroup section */")
    for grp_id, gname, children, gpath in groups:
        lines.append(f"\t\t{grp_id} /* {gname} */ = {{")
        lines.append("\t\t\tisa = PBXGroup;")
        lines.append("\t\t\tchildren = (")
        for cid in children:
            lines.append(f"\t\t\t\t{cid},")
        lines.append("\t\t\t);")
        if gname != "Main":
            lines.append(f"\t\t\tname = {q(gname)};")
        if gpath:
            lines.append(f"\t\t\tpath = {q(gpath)};")
        lines.append('\t\t\tsourceTree = "<group>";')
        lines.append("\t\t};")
    lines.append("/* End PBXGroup section */")
    lines.append("")

    lines.append("/* Begin PBXNativeTarget section */")
    for spec in targets_spec:
        tname = spec["name"]
        tid = target_ids[tname]
        cfg_list_id = target_cfg_lists[tname][0]
        pdep_id = pkg_dep_ids[tname]
        lines.extend(
            [
                f"\t\t{tid} /* {tname} */ = {{",
                "\t\t\tisa = PBXNativeTarget;",
                f"\t\t\tbuildConfigurationList = {cfg_list_id} /* Build configuration list for PBXNativeTarget \"{tname}\" */;",
                "\t\t\tbuildPhases = (",
            ]
        )
        for ph in target_build_phases[tname]:
            lines.append(f"\t\t\t\t{ph},")
        lines.append("\t\t\t);")
        lines.append("\t\t\tbuildRules = (")
        lines.append("\t\t\t);")
        lines.append("\t\t\tdependencies = (")
        if tname == "DevLook":
            for dep_id, _, ext_name, _ in dep_items:
                lines.append(f"\t\t\t\t{dep_id} /* PBXTargetDependency */,")
        lines.append("\t\t\t);")
        lines.extend(
            [
                f"\t\t\tname = {q(tname)};",
                "\t\t\tpackageProductDependencies = (",
                f"\t\t\t\t{pdep_id} /* DevLookCore */,",
            ]
        )
        lines.extend(
            [
                "\t\t\t);",
                f"\t\t\tproductName = {q(tname)};",
                f"\t\t\tproductReference = {product_ref_ids[tname]} /* {spec['product_name']} */;",
                f"\t\t\tproductType = {q(spec['product_type'])};",
                "\t\t};",
            ]
        )
    lines.append("/* End PBXNativeTarget section */")
    lines.append("")

    lines.append("/* Begin PBXProject section */")
    lines.extend(
        [
            f"\t\t{project_id} /* Project object */ = {{",
            "\t\t\tisa = PBXProject;",
            "\t\t\tattributes = {",
            "\t\t\t\tBuildIndependentTargetsInParallel = 1;",
            "\t\t\t\tLastSwiftUpdateCheck = 1600;",
            "\t\t\t\tLastUpgradeCheck = 1600;",
            "\t\t\t};",
            f"\t\t\tbuildConfigurationList = {proj_cfg_list_id} /* Build configuration list for PBXProject \"DevLook\" */;",
            '\t\t\tcompatibilityVersion = "Xcode 14.0";',
            "\t\t\tdevelopmentRegion = en;",
            "\t\t\thasScannedForEncodings = 0;",
            "\t\t\tknownRegions = (",
            "\t\t\t\ten,",
            "\t\t\t\tBase,",
            '\t\t\t\t"zh-Hans",',
            '\t\t\t\t"zh-Hant",',
            "\t\t\t\tja,",
            "\t\t\t\tko,",
            "\t\t\t\tde,",
            "\t\t\t\tfr,",
            "\t\t\t\tes,",
            "\t\t\t);",
            f"\t\t\tmainGroup = {main_group_id};",
            "\t\t\tpackageReferences = (",
            f"\t\t\t\t{local_pkg_id} /* XCLocalSwiftPackageReference \"Packages/DevLookCore\" */,",
            "\t\t\t);",
            f"\t\t\tproductRefGroup = {products_group_id} /* Products */;",
            '\t\t\tprojectDirPath = "";',
            '\t\t\tprojectRoot = "";',
            "\t\t\ttargets = (",
        ]
    )
    for spec in targets_spec:
        lines.append(f"\t\t\t\t{target_ids[spec['name']]} /* {spec['name']} */,")
    lines.extend(
        [
            "\t\t\t);",
            "\t\t};",
            "/* End PBXProject section */",
            "",
        ]
    )

    lines.append("/* Begin PBXResourcesBuildPhase section */")
    for ph_id, tname, bf_list in resources_phases:
        lines.extend(
            [
                f"\t\t{ph_id} /* Resources */ = {{",
                "\t\t\tisa = PBXResourcesBuildPhase;",
                "\t\t\tbuildActionMask = 2147483647;",
                "\t\t\tfiles = (",
            ]
        )
        for bf in bf_list:
            lines.append(f"\t\t\t\t{bf},")
        lines.extend(
            [
                "\t\t\t);",
                "\t\t\trunOnlyForDeploymentPostprocessing = 0;",
                "\t\t};",
            ]
        )
    lines.append("/* End PBXResourcesBuildPhase section */")
    lines.append("")

    lines.append("/* Begin PBXSourcesBuildPhase section */")
    for ph_id, tname, bf_list in sources_phases:
        lines.extend(
            [
                f"\t\t{ph_id} /* Sources */ = {{",
                "\t\t\tisa = PBXSourcesBuildPhase;",
                "\t\t\tbuildActionMask = 2147483647;",
                "\t\t\tfiles = (",
            ]
        )
        for bf in bf_list:
            lines.append(f"\t\t\t\t{bf},")
        lines.extend(
            [
                "\t\t\t);",
                "\t\t\trunOnlyForDeploymentPostprocessing = 0;",
                "\t\t};",
            ]
        )
    lines.append("/* End PBXSourcesBuildPhase section */")
    lines.append("")

    lines.append("/* Begin PBXTargetDependency section */")
    for dep_id, proxy_id, ext_name, ext_tid in dep_items:
        lines.extend(
            [
                f"\t\t{dep_id} /* PBXTargetDependency */ = {{",
                "\t\t\tisa = PBXTargetDependency;",
                f"\t\t\ttarget = {ext_tid} /* {ext_name} */;",
                f"\t\t\ttargetProxy = {proxy_id} /* PBXContainerItemProxy */;",
                "\t\t};",
            ]
        )
    lines.append("/* End PBXTargetDependency section */")
    lines.append("")

    lines.append("/* Begin XCBuildConfiguration section */")
    for cfg_id, cfg_name, is_debug in ((proj_debug_id, "Debug", True), (proj_release_id, "Release", False)):
        swift_cond = "DEBUG" if is_debug else '""'
        swift_opt = '"-Onone"' if is_debug else '"-O"'
        strip_flag = "NO" if is_debug else "YES"
        lines.extend(
            [
                f"\t\t{cfg_id} /* {cfg_name} */ = {{",
                "\t\t\tisa = XCBuildConfiguration;",
                "\t\t\tbuildSettings = {",
                "\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;",
                "\t\t\t\tARCHS = arm64;",
                "\t\t\t\tCLANG_ENABLE_MODULES = YES;",
                "\t\t\t\tCLANG_ENABLE_OBJC_ARC = YES;",
                '\t\t\t\tCODE_SIGN_IDENTITY = "-";',
                "\t\t\t\tCODE_SIGN_STYLE = Automatic;",
                f"\t\t\t\tCOPY_PHASE_STRIP = {strip_flag};",
                "\t\t\t\tCURRENT_PROJECT_VERSION = 2;",
                "\t\t\t\tDEAD_CODE_STRIPPING = YES;",
                f"\t\t\t\tDEPLOYMENT_POSTPROCESSING = {strip_flag};",
                "\t\t\t\tENABLE_HARDENED_RUNTIME = NO;",
                "\t\t\t\tENABLE_USER_SCRIPT_SANDBOXING = YES;",
                "\t\t\t\tLOCALIZATION_PREFERS_STRING_CATALOGS = YES;",
                "\t\t\t\tMACOSX_DEPLOYMENT_TARGET = 15.0;",
                "\t\t\t\tMARKETING_VERSION = 1.1.0;",
                "\t\t\t\tONLY_ACTIVE_ARCH = YES;",
                "\t\t\t\tSDKROOT = macosx;",
                f"\t\t\t\tSTRIP_INSTALLED_PRODUCT = {strip_flag};",
                "\t\t\t\tSTRIP_STYLE = \"non-global\";",
                f"\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = {swift_cond};",
                f"\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = {swift_opt};",
                "\t\t\t\tSWIFT_VERSION = 6.0;",
                "\t\t\t};",
                f"\t\t\tname = {cfg_name};",
                "\t\t};",
            ]
        )

    for spec in targets_spec:
        tname = spec["name"]
        _, dbg_id, rel_id = target_cfg_lists[tname]
        for cfg_id, cfg_name in ((dbg_id, "Debug"), (rel_id, "Release")):
            lines.extend(
                [
                    f"\t\t{cfg_id} /* {cfg_name} */ = {{",
                    "\t\t\tisa = XCBuildConfiguration;",
                    "\t\t\tbuildSettings = {",
                    f"\t\t\t\tAPPLICATION_EXTENSION_API_ONLY = {'YES' if spec['is_extension'] else 'NO'};",
                    "\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;",
                    f"\t\t\t\tCODE_SIGN_ENTITLEMENTS = {q(spec['entitlements'])};",
                    '\t\t\t\tCODE_SIGN_IDENTITY = "-";',
                    "\t\t\t\tCODE_SIGN_STYLE = Automatic;",
                    "\t\t\t\tCOMBINE_HIDPI_IMAGES = YES;",
                    "\t\t\t\tGENERATE_INFOPLIST_FILE = NO;",
                    f"\t\t\t\tINFOPLIST_FILE = {q(spec['infoplist'])};",
                    "\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (",
                    '\t\t\t\t\t"$(inherited)",',
                    '\t\t\t\t\t"@executable_path/../Frameworks",',
                    *(
                        ['\t\t\t\t\t"@executable_path/../../../../Frameworks",']
                        if spec["is_extension"]
                        else []
                    ),
                    "\t\t\t\t);",
                    f"\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = {q(spec['bundle_id'])};",
                    '\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";',
                    f"\t\t\t\tSKIP_INSTALL = {'YES' if spec['is_extension'] else 'NO'};",
                    "\t\t\t\tSTRING_CATALOG_GENERATE_SYMBOLS = NO;",
                    "\t\t\t};",
                    f"\t\t\tname = {cfg_name};",
                    "\t\t};",
                ]
            )
    lines.append("/* End XCBuildConfiguration section */")
    lines.append("")

    lines.append("/* Begin XCConfigurationList section */")
    lines.extend(
        [
            f'\t\t{proj_cfg_list_id} /* Build configuration list for PBXProject "DevLook" */ = {{',
            "\t\t\tisa = XCConfigurationList;",
            "\t\t\tbuildConfigurations = (",
            f"\t\t\t\t{proj_debug_id} /* Debug */,",
            f"\t\t\t\t{proj_release_id} /* Release */,",
            "\t\t\t);",
            "\t\t\tdefaultConfigurationIsVisible = 0;",
            "\t\t\tdefaultConfigurationName = Release;",
            "\t\t};",
        ]
    )
    for spec in targets_spec:
        tname = spec["name"]
        clist_id, dbg_id, rel_id = target_cfg_lists[tname]
        lines.extend(
            [
                f'\t\t{clist_id} /* Build configuration list for PBXNativeTarget "{tname}" */ = {{',
                "\t\t\tisa = XCConfigurationList;",
                "\t\t\tbuildConfigurations = (",
                f"\t\t\t\t{dbg_id} /* Debug */,",
                f"\t\t\t\t{rel_id} /* Release */,",
                "\t\t\t);",
                "\t\t\tdefaultConfigurationIsVisible = 0;",
                "\t\t\tdefaultConfigurationName = Release;",
                "\t\t};",
            ]
        )
    lines.append("/* End XCConfigurationList section */")
    lines.append("")

    lines.append("/* Begin XCLocalSwiftPackageReference section */")
    lines.extend(
        [
            f'\t\t{local_pkg_id} /* XCLocalSwiftPackageReference "Packages/DevLookCore" */ = {{',
            "\t\t\tisa = XCLocalSwiftPackageReference;",
            "\t\t\trelativePath = Packages/DevLookCore;",
            "\t\t};",
        ]
    )
    lines.append("/* End XCLocalSwiftPackageReference section */")
    lines.append("")

    lines.append("/* Begin XCSwiftPackageProductDependency section */")
    for spec in targets_spec:
        pdep_id = pkg_dep_ids[spec["name"]]
        lines.extend(
            [
                f"\t\t{pdep_id} /* DevLookCore */ = {{",
                "\t\t\tisa = XCSwiftPackageProductDependency;",
                "\t\t\tproductName = DevLookCore;",
                "\t\t};",
            ]
        )
    lines.append("/* End XCSwiftPackageProductDependency section */")
    lines.append("")

    lines.extend(
        [
            "\t};",
            f"\trootObject = {project_id} /* Project object */;",
            "}",
            "",
        ]
    )

    pbxproj_path = ROOT / "DevLook.xcodeproj" / "project.pbxproj"
    pbxproj_path.parent.mkdir(parents=True, exist_ok=True)
    pbxproj_path.write_text("\n".join(lines), encoding="utf-8")

    # Shared scheme
    scheme_dir = ROOT / "DevLook.xcodeproj" / "xcshareddata" / "xcschemes"
    scheme_dir.mkdir(parents=True, exist_ok=True)
    app_tid = target_ids["DevLook"]
    scheme_xml = f"""<?xml version="1.0" encoding="UTF-8"?>
<Scheme
   LastUpgradeVersion = "1600"
   version = "1.7">
   <BuildAction
      parallelizeBuildables = "YES"
      buildImplicitDependencies = "YES">
      <BuildActionEntries>
         <BuildActionEntry
            buildForTesting = "YES"
            buildForRunning = "YES"
            buildForProfiling = "YES"
            buildForArchiving = "YES"
            buildForAnalyzing = "YES">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{app_tid}"
               BuildableName = "DevLook.app"
               BlueprintName = "DevLook"
               ReferencedContainer = "container:DevLook.xcodeproj">
            </BuildableReference>
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <TestAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      shouldUseLaunchSchemeArgsEnv = "YES">
      <Testables>
      </Testables>
   </TestAction>
   <LaunchAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      launchStyle = "0"
      useCustomWorkingDirectory = "NO"
      ignoresPersistentStateOnLaunch = "NO"
      debugDocumentVersioning = "YES"
      debugServiceExtension = "internal"
      allowLocationSimulation = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{app_tid}"
            BuildableName = "DevLook.app"
            BlueprintName = "DevLook"
            ReferencedContainer = "container:DevLook.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction
      buildConfiguration = "Release"
      shouldUseLaunchSchemeArgsEnv = "YES"
      savedToolIdentifier = ""
      useCustomWorkingDirectory = "NO"
      debugDocumentVersioning = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{app_tid}"
            BuildableName = "DevLook.app"
            BlueprintName = "DevLook"
            ReferencedContainer = "container:DevLook.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </ProfileAction>
   <AnalyzeAction
      buildConfiguration = "Debug">
   </AnalyzeAction>
   <ArchiveAction
      buildConfiguration = "Release"
      revealArchiveInOrganizer = "YES">
   </ArchiveAction>
</Scheme>
"""
    (scheme_dir / "DevLook.xcscheme").write_text(scheme_xml, encoding="utf-8")


if __name__ == "__main__":
    generate_info_plists()
    generate_xcodeproj()
    print("Generated Info.plist files and DevLook.xcodeproj successfully.")
