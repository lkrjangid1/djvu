// ios/Classes/SwiftDjvuPlugin.swift
import Flutter
import UIKit
import DjvuKit

public class SwiftDjvuPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "djvu", binaryMessenger: registrar.messenger())
    let instance = SwiftDjvuPlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard let args = call.arguments as? [String: Any] else {
      result(FlutterError(code: "INVALID_ARGUMENTS", message: "Arguments are required", details: nil))
      return
    }
    
    guard let filePath = args["filePath"] as? String else {
      result(FlutterError(code: "INVALID_ARGUMENT", message: "File path is required", details: nil))
      return
    }
    
    do {
      switch call.method {
      case "getPageCount":
        result(try getPageCount(filePath: filePath))
        
      case "extractText":
        guard let pageNumber = args["pageNumber"] as? Int else {
          result(FlutterError(code: "INVALID_ARGUMENT", message: "Page number is required", details: nil))
          return
        }
        result(try extractText(filePath: filePath, pageNumber: pageNumber))
        
      case "renderPage":
        guard let pageNumber = args["pageNumber"] as? Int else {
          result(FlutterError(code: "INVALID_ARGUMENT", message: "Page number is required", details: nil))
          return
        }
        let width = args["width"] as? Int
        let height = args["height"] as? Int
        result(try renderPage(filePath: filePath, pageNumber: pageNumber, width: width, height: height))
        
      case "getMetadata":
        result(try getMetadata(filePath: filePath))
        
      case "isValidDjvu":
        result(isValidDjvu(filePath: filePath))
        
      default:
        result(FlutterMethodNotImplemented)
      }
    } catch {
      result(FlutterError(code: "EXCEPTION", message: error.localizedDescription, details: nil))
    }
  }

  private func getPageCount(filePath: String) throws -> Int {
    guard let document = DjvuDocument(filePath: filePath) else {
      throw NSError(domain: "DjvuPlugin", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to open document"])
    }
    return document.pageCount
  }

  private func extractText(filePath: String, pageNumber: Int) throws -> String {
    guard let document = DjvuDocument(filePath: filePath) else {
      throw NSError(domain: "DjvuPlugin", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to open document"])
    }
    
    guard pageNumber >= 0 && pageNumber < document.pageCount else {
      throw NSError(domain: "DjvuPlugin", code: 2, userInfo: [NSLocalizedDescriptionKey: "Invalid page number"])
    }
    
    guard let page = document.page(at: pageNumber) else {
      throw NSError(domain: "DjvuPlugin", code: 3, userInfo: [NSLocalizedDescriptionKey: "Failed to load page"])
    }
    
    return page.text ?? ""
  }

  private func renderPage(filePath: String, pageNumber: Int, width: Int?, height: Int?) throws -> FlutterStandardTypedData {
    guard let document = DjvuDocument(filePath: filePath) else {
      throw NSError(domain: "DjvuPlugin", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to open document"])
    }
    
    guard pageNumber >= 0 && pageNumber < document.pageCount else {
      throw NSError(domain: "DjvuPlugin", code: 2, userInfo: [NSLocalizedDescriptionKey: "Invalid page number"])
    }
    
    guard let page = document.page(at: pageNumber) else {
      throw NSError(domain: "DjvuPlugin", code: 3, userInfo: [NSLocalizedDescriptionKey: "Failed to load page"])
    }
    
    // Get original dimensions
    let pageSize = page.size
    
    // Calculate target dimensions
    let targetWidth = width != nil ? CGFloat(width!) : pageSize.width
    let targetHeight = height != nil ? CGFloat(height!) : (pageSize.height * targetWidth / pageSize.width)
    
    // Create context and render image
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let bitmapInfo = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)
    
    guard let context = CGContext(data: nil,
                                 width: Int(targetWidth),
                                 height: Int(targetHeight),
                                 bitsPerComponent: 8,
                                 bytesPerRow: 0,
                                 space: colorSpace,
                                 bitmapInfo: bitmapInfo.rawValue) else {
      throw NSError(domain: "DjvuPlugin", code: 4, userInfo: [NSLocalizedDescriptionKey: "Failed to create graphics context"])
    }
    
    // Scale context
    context.scaleBy(x: targetWidth / pageSize.width, y: targetHeight / pageSize.height)
    
    // Render the page to the context
    page.render(to: context)
    
    // Get image from context
    guard let cgImage = context.makeImage() else {
      throw NSError(domain: "DjvuPlugin", code: 5, userInfo: [NSLocalizedDescriptionKey: "Failed to create image"])
    }
    
    let uiImage = UIImage(cgImage: cgImage)
    
    // Convert to PNG data
    guard let imageData = uiImage.pngData() else {
      throw NSError(domain: "DjvuPlugin", code: 6, userInfo: [NSLocalizedDescriptionKey: "Failed to create PNG data"])
    }
    
    return FlutterStandardTypedData(bytes: imageData)
  }

  private func getMetadata(filePath: String) throws -> [String: String] {
    guard let document = DjvuDocument(filePath: filePath) else {
      throw NSError(domain: "DjvuPlugin", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to open document"])
    }
    
    var metadata: [String: String] = [:]
    
    // Extract metadata
    if let title = document.title {
      metadata["title"] = title
    }
    
    if let author = document.author {
      metadata["author"] = author
    }
    
    if let subject = document.subject {
      metadata["subject"] = subject
    }
    
    if let keywords = document.keywords {
      metadata["keywords"] = keywords
    }
    
    if let creator = document.creator {
      metadata["creator"] = creator
    }
    
    if let producer = document.producer {
      metadata["producer"] = producer
    }
    
    if let creationDate = document.creationDate {
      let dateFormatter = DateFormatter()
      dateFormatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
      metadata["creationDate"] = dateFormatter.string(from: creationDate)
    }
    
    if let modificationDate = document.modificationDate {
      let dateFormatter = DateFormatter()
      dateFormatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
      metadata["modificationDate"] = dateFormatter.string(from: modificationDate)
    }
    
    return metadata
  }

  private func isValidDjvu(filePath: String) -> Bool {
    if !FileManager.default.fileExists(atPath: filePath) {
      return false
    }
    
    return DjvuDocument(filePath: filePath)?.pageCount ?? 0 > 0
  }
}