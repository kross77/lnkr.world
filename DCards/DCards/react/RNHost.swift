//
//  RNHost.swift
//  DCards
//
//  Created by Ales Krasouski on 27/08/2025.
//


import Foundation
import React

final class RNHost: NSObject, RCTBridgeDelegate {
  static let shared = RNHost()
  private override init() { super.init() }

  lazy var bridge: RCTBridge = {
    RCTBridge(delegate: self, launchOptions: nil)!
  }()

  func sourceURL(for bridge: RCTBridge!) -> URL! {
    #if DEBUG
    return RCTBundleURLProvider.sharedSettings()
      .jsBundleURL(forBundleRoot: "js/index", fallbackResource: nil)
    #else
    return Bundle.main.url(forResource: "main", withExtension: "jsbundle")
    #endif
  }
}
