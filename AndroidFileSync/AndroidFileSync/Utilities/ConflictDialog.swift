//
//  ConflictDialog.swift
//  AndroidFileSync
//
//  A polished native upload-conflict dialog built with NSPanel.
//  Replaces the raw NSAlert which doesn't handle long filenames well.
//

import AppKit

enum ConflictDialog {

    enum Choice {
        case replace      // Replace / Replace All
        case skip         // Skip Conflicts
        case cancel
    }

    enum SingleConflictChoice {
        case skipThisFile
        case overwriteThisFile
        case skipAllDuplicates
        case overwriteAllDuplicates
        case stop
    }

    /// Present a styled conflict resolution dialog centered on the app window.
    ///
    /// - Parameters:
    ///   - conflictNames: File names that already exist on the device
    ///   - totalCount: Total files being uploaded (to decide if Skip is shown)
    @MainActor
    static func show(conflictNames: [String], totalCount: Int) -> Choice {

        let isMultiple   = conflictNames.count > 1
        let hasNonConflict = totalCount > conflictNames.count

        // ── Panel ─────────────────────────────────────────────────────────
        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 260),
            styleMask:   [.titled, .closable],
            backing:     .buffered,
            defer:       false
        )
        panel.title                       = "File Conflict"
        panel.isMovableByWindowBackground = true
        panel.level                       = .modalPanel

        let content = panel.contentView!

        // ── Warning icon ──────────────────────────────────────────────────
        let iconView = NSImageView()
        iconView.translatesAutoresizingMaskIntoConstraints = false
        if let img = NSImage(systemSymbolName: "exclamationmark.triangle.fill",
                             accessibilityDescription: nil) {
            let cfg = NSImage.SymbolConfiguration(pointSize: 28, weight: .medium)
                .applying(.init(paletteColors: [.white, .systemOrange]))
            iconView.image = img.withSymbolConfiguration(cfg)
        }
        iconView.imageScaling = .scaleProportionallyUpOrDown
        content.addSubview(iconView)

        // ── Title label ───────────────────────────────────────────────────
        let titleLabel = NSTextField(labelWithString: isMultiple
            ? "\(conflictNames.count) files already exist on the device"
            : "\"\(conflictNames[0])\" already exists")
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font      = .systemFont(ofSize: 14, weight: .semibold)
        titleLabel.textColor = .labelColor
        titleLabel.lineBreakMode = .byWordWrapping
        titleLabel.preferredMaxLayoutWidth = 320
        content.addSubview(titleLabel)

        // ── File list (scrollable) ────────────────────────────────────────
        let scrollView  = NSScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.hasVerticalScroller   = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers    = true
        scrollView.borderType            = .bezelBorder
        scrollView.wantsLayer            = true
        scrollView.layer?.cornerRadius   = 6

        let displayLimit = 15
        let listText: String
        if conflictNames.count > displayLimit {
            let visibleNames = conflictNames.prefix(displayLimit).map { "  \($0)" }
            let remainingCount = conflictNames.count - displayLimit
            listText = (visibleNames + ["  ... and \(remainingCount) more files"]).joined(separator: "\n")
        } else {
            listText = conflictNames.map { "  \($0)" }.joined(separator: "\n")
        }
        
        let textView = NSTextView()
        textView.string        = listText
        textView.isEditable    = false
        textView.isSelectable  = false
        textView.font          = .monospacedSystemFont(ofSize: 11.5, weight: .regular)
        textView.textColor     = .secondaryLabelColor
        textView.backgroundColor = .clear
        textView.textContainerInset = NSSize(width: 4, height: 6)

        scrollView.documentView = textView
        content.addSubview(scrollView)

        // ── "Do you want to replace?" label ──────────────────────────────
        let questionLabel = NSTextField(labelWithString: isMultiple
            ? "Do you want to replace the existing files?"
            : "Do you want to replace the existing file?")
        questionLabel.translatesAutoresizingMaskIntoConstraints = false
        questionLabel.font      = .systemFont(ofSize: 12)
        questionLabel.textColor = .secondaryLabelColor
        content.addSubview(questionLabel)

        // ── Buttons ───────────────────────────────────────────────────────
        let cancelBtn = NSButton(title: "Cancel", target: nil, action: nil)
        cancelBtn.translatesAutoresizingMaskIntoConstraints = false
        cancelBtn.bezelStyle    = .rounded
        cancelBtn.keyEquivalent = "\u{1B}"
        content.addSubview(cancelBtn)

        var skipBtn: NSButton? = nil
        if hasNonConflict {
            let btn = NSButton(title: "Skip Conflicts", target: nil, action: nil)
            btn.translatesAutoresizingMaskIntoConstraints = false
            btn.bezelStyle = .rounded
            content.addSubview(btn)
            skipBtn = btn
        }

        let replaceBtn = NSButton(title: isMultiple ? "Replace All" : "Replace",
                                  target: nil, action: nil)
        replaceBtn.translatesAutoresizingMaskIntoConstraints = false
        replaceBtn.bezelStyle    = .rounded
        replaceBtn.keyEquivalent = "\r"
        content.addSubview(replaceBtn)

        // ── Layout ────────────────────────────────────────────────────────
        let h: CGFloat = 18   // horizontal pad
        let v: CGFloat = 16   // vertical pad

        NSLayoutConstraint.activate([
            // icon — top-left
            iconView.topAnchor.constraint(equalTo: content.topAnchor, constant: v),
            iconView.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: h),
            iconView.widthAnchor.constraint(equalToConstant: 30),
            iconView.heightAnchor.constraint(equalToConstant: 30),

            // title — right of icon, vertically centred with it
            titleLabel.centerYAnchor.constraint(equalTo: iconView.centerYAnchor),
            titleLabel.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 10),
            titleLabel.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -h),

            // file list — below title
            scrollView.topAnchor.constraint(equalTo: iconView.bottomAnchor, constant: 12),
            scrollView.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: h),
            scrollView.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -h),
            scrollView.heightAnchor.constraint(equalToConstant: 90),

            // question
            questionLabel.topAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: 10),
            questionLabel.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: h),
            questionLabel.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -h),

            // Replace button — bottom right
            replaceBtn.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -h),
            replaceBtn.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -v),
            replaceBtn.widthAnchor.constraint(greaterThanOrEqualToConstant: 100),
        ])

        if let skip = skipBtn {
            NSLayoutConstraint.activate([
                skip.trailingAnchor.constraint(equalTo: replaceBtn.leadingAnchor, constant: -8),
                skip.bottomAnchor.constraint(equalTo: replaceBtn.bottomAnchor),
                skip.widthAnchor.constraint(greaterThanOrEqualToConstant: 110),

                cancelBtn.trailingAnchor.constraint(equalTo: skip.leadingAnchor, constant: -8),
                cancelBtn.bottomAnchor.constraint(equalTo: replaceBtn.bottomAnchor),
                cancelBtn.widthAnchor.constraint(greaterThanOrEqualToConstant: 80),
            ])
        } else {
            NSLayoutConstraint.activate([
                cancelBtn.trailingAnchor.constraint(equalTo: replaceBtn.leadingAnchor, constant: -8),
                cancelBtn.bottomAnchor.constraint(equalTo: replaceBtn.bottomAnchor),
                cancelBtn.widthAnchor.constraint(greaterThanOrEqualToConstant: 80),
            ])
        }

        // ── Resize panel to fit question label at bottom ──────────────────
        // Enough height for icon+list+question+buttons+padding
        let totalHeight: CGFloat = v + 30 + 12 + 90 + 10 + 20 + 12 + 32 + v
        panel.setContentSize(NSSize(width: 400, height: totalHeight))

        // ── Centre on app window ──────────────────────────────────────────
        if let appWindow = NSApp.keyWindow ?? NSApp.mainWindow {
            let wf = appWindow.frame
            let pf = panel.frame
            panel.setFrameOrigin(NSPoint(x: wf.midX - pf.width / 2,
                                         y: wf.midY - pf.height / 2))
        } else {
            panel.center()
        }

        // ── Wire actions ──────────────────────────────────────────────────
        var result: Choice = .cancel

        let cancelAction = Trampoline { NSApp.stopModal() }
        cancelBtn.target = cancelAction
        cancelBtn.action = #selector(Trampoline.fire)

        let replaceAction = Trampoline { result = .replace; NSApp.stopModal(withCode: .OK) }
        replaceBtn.target = replaceAction
        replaceBtn.action = #selector(Trampoline.fire)

        var skipTrampoline: Trampoline? = nil
        if let skip = skipBtn {
            let t = Trampoline { result = .skip; NSApp.stopModal(withCode: .OK) }
            skip.target = t
            skip.action = #selector(Trampoline.fire)
            skipTrampoline = t
        }
        _ = skipTrampoline  // silence unused warning

        panel.makeKeyAndOrderFront(nil)
        NSApp.runModal(for: panel)
        panel.orderOut(nil)

        return result
    }

    /// Present a per-file conflict resolution dialog with 5 choices:
    /// Skip This File, Overwrite This File, Skip All Duplicates, Overwrite All Duplicates, and Stop.
    @MainActor
    static func showSingleFileConflict(
        fileName: String,
        destinationPath: String,
        conflictIndex: Int,
        totalConflicts: Int
    ) -> SingleConflictChoice {

        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 460, height: 280),
            styleMask:   [.titled, .closable],
            backing:     .buffered,
            defer:       false
        )
        panel.title                       = String.localized("conflict_dialog_title")
        panel.isMovableByWindowBackground = true
        panel.level                       = .modalPanel

        let container = NSView()
        container.translatesAutoresizingMaskIntoConstraints = false

        // ── Warning icon ──────────────────────────────────────────────────
        let iconView = NSImageView()
        iconView.translatesAutoresizingMaskIntoConstraints = false
        if let img = NSImage(systemSymbolName: "exclamationmark.triangle.fill",
                             accessibilityDescription: nil) {
            let cfg = NSImage.SymbolConfiguration(pointSize: 28, weight: .medium)
                .applying(.init(paletteColors: [.white, .systemOrange]))
            iconView.image = img.withSymbolConfiguration(cfg)
        }
        iconView.imageScaling = .scaleProportionallyUpOrDown
        container.addSubview(iconView)

        // ── Title label ───────────────────────────────────────────────────
        let titleLabel = NSTextField(wrappingLabelWithString: String.localized("conflict_file_exists_format", fileName))
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font      = .systemFont(ofSize: 14, weight: .semibold)
        titleLabel.textColor = .labelColor
        titleLabel.preferredMaxLayoutWidth = 384
        container.addSubview(titleLabel)

        // ── Destination path & progress badge ─────────────────────────────
        let infoBox = NSView()
        infoBox.translatesAutoresizingMaskIntoConstraints = false
        infoBox.wantsLayer = true
        infoBox.layer?.cornerRadius = 6
        infoBox.layer?.backgroundColor = NSColor.controlBackgroundColor.cgColor
        infoBox.layer?.borderWidth = 1
        infoBox.layer?.borderColor = NSColor.separatorColor.cgColor
        container.addSubview(infoBox)

        let destLabel = NSTextField(labelWithString: String.localized("conflict_destination_format", destinationPath))
        destLabel.translatesAutoresizingMaskIntoConstraints = false
        destLabel.font = .monospacedSystemFont(ofSize: 11, weight: .regular)
        destLabel.textColor = .secondaryLabelColor
        destLabel.lineBreakMode = .byTruncatingMiddle
        destLabel.maximumNumberOfLines = 1
        infoBox.addSubview(destLabel)

        let progressLabel = NSTextField(labelWithString: String.localized("conflict_progress_format", conflictIndex, totalConflicts))
        progressLabel.translatesAutoresizingMaskIntoConstraints = false
        progressLabel.font = .systemFont(ofSize: 11.5, weight: .medium)
        progressLabel.textColor = .secondaryLabelColor
        infoBox.addSubview(progressLabel)

        NSLayoutConstraint.activate([
            destLabel.topAnchor.constraint(equalTo: infoBox.topAnchor, constant: 8),
            destLabel.leadingAnchor.constraint(equalTo: infoBox.leadingAnchor, constant: 10),
            destLabel.trailingAnchor.constraint(equalTo: infoBox.trailingAnchor, constant: -10),

            progressLabel.topAnchor.constraint(equalTo: destLabel.bottomAnchor, constant: 4),
            progressLabel.leadingAnchor.constraint(equalTo: infoBox.leadingAnchor, constant: 10),
            progressLabel.trailingAnchor.constraint(equalTo: infoBox.trailingAnchor, constant: -10),
            progressLabel.bottomAnchor.constraint(equalTo: infoBox.bottomAnchor, constant: -8),
        ])

        // ── Question label ────────────────────────────────────────────────
        let questionLabel = NSTextField(wrappingLabelWithString: String.localized("conflict_overwrite_file_question"))
        questionLabel.translatesAutoresizingMaskIntoConstraints = false
        questionLabel.font      = .systemFont(ofSize: 12)
        questionLabel.textColor = .secondaryLabelColor
        questionLabel.preferredMaxLayoutWidth = 424
        container.addSubview(questionLabel)

        // ── 5 Action Buttons ──────────────────────────────────────────────
        let skipThisBtn = NSButton(title: String.localized("conflict_btn_skip_this_file"), target: nil, action: nil)
        skipThisBtn.bezelStyle = .rounded

        let overwriteThisBtn = NSButton(title: String.localized("conflict_btn_overwrite_this_file"), target: nil, action: nil)
        overwriteThisBtn.bezelStyle = .rounded

        let skipAllBtn = NSButton(title: String.localized("conflict_btn_skip_all_duplicates"), target: nil, action: nil)
        skipAllBtn.bezelStyle = .rounded

        let overwriteAllBtn = NSButton(title: String.localized("conflict_btn_overwrite_all_duplicates"), target: nil, action: nil)
        overwriteAllBtn.bezelStyle = .rounded

        let row1 = NSStackView(views: [skipThisBtn, overwriteThisBtn])
        row1.translatesAutoresizingMaskIntoConstraints = false
        row1.orientation = .horizontal
        row1.distribution = .fillEqually
        row1.spacing = 10
        container.addSubview(row1)

        let row2 = NSStackView(views: [skipAllBtn, overwriteAllBtn])
        row2.translatesAutoresizingMaskIntoConstraints = false
        row2.orientation = .horizontal
        row2.distribution = .fillEqually
        row2.spacing = 10
        container.addSubview(row2)

        let separator = NSBox()
        separator.translatesAutoresizingMaskIntoConstraints = false
        separator.boxType = .separator
        container.addSubview(separator)

        let stopBtn = NSButton(title: String.localized("conflict_btn_stop"), target: nil, action: nil)
        stopBtn.translatesAutoresizingMaskIntoConstraints = false
        stopBtn.bezelStyle    = .rounded
        stopBtn.keyEquivalent = "\u{1B}"
        container.addSubview(stopBtn)

        // ── Layout ────────────────────────────────────────────────────────
        let h: CGFloat = 18
        let v: CGFloat = 16
        let widthConstraint = container.widthAnchor.constraint(equalToConstant: 460)
        let titleCenterY = titleLabel.centerYAnchor.constraint(equalTo: iconView.centerYAnchor)
        titleCenterY.priority = .defaultHigh

        NSLayoutConstraint.activate([
            widthConstraint,

            iconView.topAnchor.constraint(equalTo: container.topAnchor, constant: v),
            iconView.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: h),
            iconView.widthAnchor.constraint(equalToConstant: 30),
            iconView.heightAnchor.constraint(equalToConstant: 30),

            titleLabel.topAnchor.constraint(greaterThanOrEqualTo: container.topAnchor, constant: v),
            titleCenterY,
            titleLabel.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 10),
            titleLabel.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -h),

            infoBox.topAnchor.constraint(greaterThanOrEqualTo: iconView.bottomAnchor, constant: 12),
            infoBox.topAnchor.constraint(greaterThanOrEqualTo: titleLabel.bottomAnchor, constant: 12),
            infoBox.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: h),
            infoBox.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -h),

            questionLabel.topAnchor.constraint(equalTo: infoBox.bottomAnchor, constant: 12),
            questionLabel.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: h),
            questionLabel.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -h),

            row1.topAnchor.constraint(equalTo: questionLabel.bottomAnchor, constant: 12),
            row1.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: h),
            row1.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -h),

            row2.topAnchor.constraint(equalTo: row1.bottomAnchor, constant: 8),
            row2.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: h),
            row2.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -h),

            separator.topAnchor.constraint(equalTo: row2.bottomAnchor, constant: 12),
            separator.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: h),
            separator.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -h),

            stopBtn.topAnchor.constraint(equalTo: separator.bottomAnchor, constant: 12),
            stopBtn.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -h),
            stopBtn.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -v),
            stopBtn.widthAnchor.constraint(greaterThanOrEqualToConstant: 96),
        ])

        container.layoutSubtreeIfNeeded()
        let fittedSize = container.fittingSize
        widthConstraint.isActive = false
        panel.setContentSize(fittedSize)
        container.translatesAutoresizingMaskIntoConstraints = true
        container.frame = NSRect(origin: .zero, size: fittedSize)
        container.autoresizingMask = [.width, .height]
        panel.contentView = container

        // ── Centre on app window ──────────────────────────────────────────
        if let appWindow = NSApp.keyWindow ?? NSApp.mainWindow {
            let wf = appWindow.frame
            let pf = panel.frame
            panel.setFrameOrigin(NSPoint(x: wf.midX - pf.width / 2,
                                         y: wf.midY - pf.height / 2))
        } else {
            panel.center()
        }

        // ── Wire actions ──────────────────────────────────────────────────
        var result: SingleConflictChoice = .stop

        let closeDelegate = PanelCloseDelegate {
            result = .stop
            NSApp.stopModal()
        }
        panel.delegate = closeDelegate

        let skipThisAction = Trampoline { result = .skipThisFile; NSApp.stopModal(withCode: .OK) }
        skipThisBtn.target = skipThisAction
        skipThisBtn.action = #selector(Trampoline.fire)

        let overwriteThisAction = Trampoline { result = .overwriteThisFile; NSApp.stopModal(withCode: .OK) }
        overwriteThisBtn.target = overwriteThisAction
        overwriteThisBtn.action = #selector(Trampoline.fire)

        let skipAllAction = Trampoline { result = .skipAllDuplicates; NSApp.stopModal(withCode: .OK) }
        skipAllBtn.target = skipAllAction
        skipAllBtn.action = #selector(Trampoline.fire)

        let overwriteAllAction = Trampoline { result = .overwriteAllDuplicates; NSApp.stopModal(withCode: .OK) }
        overwriteAllBtn.target = overwriteAllAction
        overwriteAllBtn.action = #selector(Trampoline.fire)

        let stopAction = Trampoline { result = .stop; NSApp.stopModal() }
        stopBtn.target = stopAction
        stopBtn.action = #selector(Trampoline.fire)

        let retained = [skipThisAction, overwriteThisAction, skipAllAction, overwriteAllAction, stopAction]
        withExtendedLifetime((retained, closeDelegate)) {
            panel.makeKeyAndOrderFront(nil)
            NSApp.runModal(for: panel)
            panel.orderOut(nil)
        }

        return result
    }
}

// MARK: - PanelCloseDelegate

private final class PanelCloseDelegate: NSObject, NSWindowDelegate {
    private let onClose: () -> Void
    init(_ onClose: @escaping () -> Void) { self.onClose = onClose }
    func windowWillClose(_ notification: Notification) { onClose() }
}

// MARK: - Trampoline

private final class Trampoline: NSObject {
    private let block: () -> Void
    init(_ block: @escaping () -> Void) { self.block = block }
    @objc func fire() { block() }
}
