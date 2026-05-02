import Cocoa

/// Sheet that lets the user override a `NeewerLight`'s detected device type with
/// any entry from the lights database. Bluetooth-name auto-detection occasionally
/// picks the wrong type (or fails to match a newer model); this panel is the
/// recovery path that doesn't require the user to hand-enter command patterns.
final class DeviceTypePickerPanel: NSWindowController {

    /// One picker row, sorted by `type` ascending in the popup.
    struct Entry {
        let type: UInt8
        let label: String
    }

    private var panel: NSPanel!
    private var popup: NSPopUpButton!
    private var okButton: NSButton!
    private var cancelButton: NSButton!
    private let entries: [Entry]
    private let onCommit: (UInt8?) -> Void

    /// - Parameters:
    ///   - currentType: the device's current `lightType`; used to pre-select the popup.
    ///   - entries: rows to show, in display order. The caller builds these from
    ///     `ContentManager.shared.allLightDbItems()` so the panel stays UI-only.
    ///   - onCommit: invoked with the chosen type on OK, or with `nil` on Cancel.
    convenience init(currentType: UInt8,
                     entries: [Entry],
                     onCommit: @escaping (UInt8?) -> Void) {
        self.init(entries: entries, onCommit: onCommit)
        buildPanel(currentType: currentType)
    }

    private init(entries: [Entry], onCommit: @escaping (UInt8?) -> Void) {
        self.entries = entries
        self.onCommit = onCommit
        super.init(window: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func buildPanel(currentType: UInt8) {
        panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 360, height: 150),
                        styleMask: [.titled, .closable], backing: .buffered, defer: false)
        panel.title = "Change device type".localized

        let label = NSTextField(labelWithString: "Choose device type:".localized)
        label.frame = NSRect(x: 20, y: 100, width: 320, height: 20)
        panel.contentView?.addSubview(label)

        popup = NSPopUpButton(frame: NSRect(x: 20, y: 65, width: 320, height: 26), pullsDown: false)
        for entry in entries {
            popup.addItem(withTitle: entry.label)
            popup.lastItem?.tag = Int(entry.type)
        }
        if let idx = entries.firstIndex(where: { $0.type == currentType }) {
            popup.selectItem(at: idx)
        }
        panel.contentView?.addSubview(popup)

        cancelButton = NSButton(title: "Cancel".localized, target: self, action: #selector(cancelAction))
        cancelButton.bezelStyle = .rounded
        cancelButton.sizeToFit()

        okButton = NSButton(title: "OK".localized, target: self, action: #selector(okAction))
        okButton.bezelStyle = .rounded
        okButton.keyEquivalent = "\r"
        okButton.sizeToFit()

        let btnY: CGFloat = 20
        let spacing: CGFloat = 10
        okButton.frame.origin = NSPoint(x: 360 - 20 - okButton.frame.width, y: btnY)
        cancelButton.frame.origin = NSPoint(x: okButton.frame.minX - spacing - cancelButton.frame.width, y: btnY)
        panel.contentView?.addSubview(cancelButton)
        panel.contentView?.addSubview(okButton)

        self.window = panel
    }

    func show() {
        NSApp.mainWindow?.beginSheet(panel, completionHandler: nil)
    }

    @objc private func okAction() {
        let selectedType = UInt8(clamping: popup.selectedItem?.tag ?? 0)
        onCommit(selectedType)
        closePanel()
    }

    @objc private func cancelAction() {
        onCommit(nil)
        closePanel()
    }

    private func closePanel() {
        panel.orderOut(nil)
        if let parent = panel.sheetParent {
            parent.endSheet(panel)
        } else {
            NSApp.mainWindow?.endSheet(panel)
        }
    }
}
