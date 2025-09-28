//
//  DataManager.swift
//  ActorKnowledge
//

import Foundation

class DataManager {
    private let jsonFileName = "actor_map.json"
    private let configFileName = "config.json"
    
    private var applicationSupportURL: URL {
        let urls = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)
        let appSupportURL = urls[0].appendingPathComponent("ActorKnowledge")
        
        // Create directory if it doesn't exist
        if !FileManager.default.fileExists(atPath: appSupportURL.path) {
            try? FileManager.default.createDirectory(at: appSupportURL, withIntermediateDirectories: true, attributes: nil)
        }
        
        return appSupportURL
    }
    
    var jsonFileURL: URL {
        return applicationSupportURL.appendingPathComponent(jsonFileName)
    }
    
    private var configFileURL: URL {
        return applicationSupportURL.appendingPathComponent(configFileName)
    }
    
    func loadActorData() async throws -> [String: ActorData] {
        // Try Application Support first, then bundle
        let urls = [jsonFileURL, Bundle.main.url(forResource: "actor_map", withExtension: "json")].compactMap { $0 }
        
        for url in urls {
            if FileManager.default.fileExists(atPath: url.path) {
                let data = try Data(contentsOf: url)
                return try JSONDecoder().decode([String: ActorData].self, from: data)
            }
        }
        
        return [:] // Return empty dictionary if no file found
    }
    
    func runPythonScript(csvURL: URL, progressCallback: @escaping (String) async -> Void) async throws {
        guard let scriptURL = Bundle.main.url(forResource: "build_actor_map_tmdb_full", withExtension: "py") else {
            throw NSError(domain: "DataManager", code: 1, userInfo: [NSLocalizedDescriptionKey: "Python script not found in bundle"])
        }
        
        let process = Process()
        
        // Robust Python detection
        let pythonPath = try await findPython()
        process.executableURL = URL(fileURLWithPath: pythonPath)
        
        if pythonPath.hasSuffix("env") {
            process.arguments = ["python3", scriptURL.path, csvURL.path, jsonFileURL.path]
        } else {
            process.arguments = [scriptURL.path, csvURL.path, jsonFileURL.path]
        }
        
        // Set environment variables
        var environment = ProcessInfo.processInfo.environment
        environment["TMDB_API_KEY"] = UserDefaults.standard.string(forKey: "TMDB_API_KEY") ?? "256ececd9af1fe69b68b2565b6eca47f"
        process.environment = environment
        
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        
        // Read output in real-time
        pipe.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            if !data.isEmpty {
                let output = String(data: data, encoding: .utf8) ?? ""
                Task {
                    await progressCallback(output.trimmingCharacters(in: .whitespacesAndNewlines))
                }
            }
        }
        
        try process.run()
        process.waitUntilExit()
        
        // Clean up
        pipe.fileHandleForReading.readabilityHandler = nil
        
        if process.terminationStatus != 0 {
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let output = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw NSError(domain: "DataManager", code: Int(process.terminationStatus), userInfo: [NSLocalizedDescriptionKey: "Python script failed: \(output)"])
        }
    }
    
    private func findPython() async throws -> String {
        // Try to find python3 using which
        let whichProcess = Process()
        whichProcess.executableURL = URL(fileURLWithPath: "/usr/bin/which")
        whichProcess.arguments = ["python3"]
        
        let pipe = Pipe()
        whichProcess.standardOutput = pipe
        
        try whichProcess.run()
        whichProcess.waitUntilExit()
        
        if whichProcess.terminationStatus == 0 {
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let path = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
            if let path = path, !path.isEmpty {
                return path
            }
        }
        
        // Fallback options
        let fallbackPaths = [
            "/usr/bin/python3",
            "/usr/local/bin/python3",
            "/opt/homebrew/bin/python3",
            "/usr/bin/env"
        ]
        
        for path in fallbackPaths {
            if FileManager.default.fileExists(atPath: path) {
                return path
            }
        }
        
        return "/usr/bin/env"
    }
}
