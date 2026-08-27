import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "NativeTabBar") {
      registrar.register(
        NativeTabBarFactory(messenger: registrar.messenger()),
        withId: "uniparthenope/native_tab_bar"
      )
    }
  }
}

// MARK: - Tab bar nativa (Liquid Glass di sistema su iOS 18+/26)
//
// UITabBar vera incapsulata in un FlutterPlatformView. La configurazione
// arriva dal canale `uniparthenope/native_tab_bar` con parametri
// { "items": [ { "title", "icon" } ], "tint": "#RRGGBB" } e i tocchi tornano
// a Dart come invokeMethod("onTap", { "index": i }).
// Tutto vive in questo file perche' AppDelegate.swift e' gia' nel target
// Xcode: un file Swift separato andrebbe aggiunto a mano al progetto.

/// Contenitore della tab bar: il platform view e' un NSObject (come chiede
/// FlutterPlatformView), quindi il layout della barra vive qui.
private final class TabBarContainerView: UIView {
    let tabBar = UITabBar()

    override init(frame: CGRect) {
        super.init(frame: frame)
        addSubview(tabBar)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) non supportato")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        tabBar.frame = bounds
    }
}

/// Vista nativa della tab bar. `itemForIndex` tiene i UITabBarItem cosi'
/// possiamo aggiornarne il titolo quando cambia la lingua senza ricreare
/// la barra (il testo e' l'unica cosa che cambia a runtime).
final class NativeTabBarView: NSObject, FlutterPlatformView {
    private let container = TabBarContainerView()
    private var tabBar: UITabBar { container.tabBar }
    private var channel: FlutterMethodChannel?
    private var itemForIndex: [Int: UITabBarItem] = [:]

    init(messenger: FlutterBinaryMessenger, viewId: Int64, args: Any?) {
        super.init()

        tabBar.delegate = self
        if #available(iOS 15.0, *) {
            tabBar.scrollEdgeAppearance = tabBar.standardAppearance
        }

        // Un canale PER BARRA, con l'id della vista in coda al nome: il lato
        // Dart apre lo stesso nome in onPlatformViewCreated. Prima il nome
        // era uguale per tutte le barre e l'ultima nata rubava i tocchi alle
        // altre, lasciandole mute quando veniva chiusa.
        channel = FlutterMethodChannel(
            name: "uniparthenope/native_tab_bar/\(viewId)",
            binaryMessenger: messenger
        )
        channel?.setMethodCallHandler { [weak self] call, _ in
            guard call.method == "setItems",
                  let payload = call.arguments as? [String: Any]
            else { return }
            self?.apply(payload)
        }
        if let initial = args as? [String: Any] {
            apply(initial)
        }
    }

    func view() -> UIView { container }

    private func apply(_ payload: [String: Any]) {
        if let tint = Self.color(fromHex: payload["tint"] as? String) {
            tabBar.tintColor = tint
        }
        guard let items = payload["items"] as? [[String: Any]] else { return }

        // Al primo caricamento gli items non esistono: vanno creati. Dopo,
        // basta aggiornare il titolo (cambio lingua) senza buttare via la
        // barra — ricrearla a ogni rebuild Flutter farebbe saltare la
        // selezione e l'eventuale animazione in corso.
        if itemForIndex.isEmpty {
            tabBar.items = items.enumerated().map { index, dict in
                let item = UITabBarItem(
                    title: dict["title"] as? String,
                    image: UIImage(systemName: (dict["icon"] as? String) ?? "circle"),
                    tag: index
                )
                itemForIndex[index] = item
                return item
            }
        } else {
            for (index, dict) in items.enumerated() {
                itemForIndex[index]?.title = dict["title"] as? String
            }
        }

        // Voce accesa: senza questo, ogni volta che si cambia schermata la
        // barra veniva ricreata da zero e tornava muta (nessuna tab
        // evidenziata), quindi non si capiva piu' dove ci si trovava.
        if let selected = payload["selectedIndex"] as? Int,
           let item = itemForIndex[selected] {
            tabBar.selectedItem = item
        } else if payload["selectedIndex"] is NSNull {
            tabBar.selectedItem = nil
        }
    }

    private static func color(fromHex hex: String?) -> UIColor? {
        guard let hex, hex.hasPrefix("#"), hex.count == 7,
              let value = Int(hex.dropFirst(), radix: 16)
        else { return nil }
        return UIColor(
            red: CGFloat((value >> 16) & 0xFF) / 255.0,
            green: CGFloat((value >> 8) & 0xFF) / 255.0,
            blue: CGFloat(value & 0xFF) / 255.0,
            alpha: 1.0
        )
    }
}

extension NativeTabBarView: UITabBarDelegate {
    func tabBar(_ tabBar: UITabBar, didSelect item: UITabBarItem) {
        channel?.invokeMethod("onTap", arguments: ["index": item.tag])
    }
}

/// Factory registrata qui sopra: Dart la istanzia con il viewType
/// "uniparthenope/native_tab_bar" via UiKitView.
final class NativeTabBarFactory: NSObject, FlutterPlatformViewFactory {
    private let messenger: FlutterBinaryMessenger

    init(messenger: FlutterBinaryMessenger) {
        self.messenger = messenger
        super.init()
    }

    func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
        FlutterStandardMessageCodec.sharedInstance()
    }

    func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
        NativeTabBarView(messenger: messenger, viewId: viewId, args: args)
    }
}
