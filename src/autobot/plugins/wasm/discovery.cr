require "autobot"
require "wasmer"
require "./manifest"
require "./tool"

module Autobot
  module Plugins
    module Wasm
      module Discovery
        def self.discover(wasm_dir : String, store : Wasmer::Store) : Array(Tools::Tool)
          tools = [] of Tools::Tool

          unless Dir.exists?(wasm_dir)
            Log.info { "Wasm directory not found: #{wasm_dir}" }
            return tools
          end

          Dir.glob(File.join(wasm_dir, "*.json")).each do |manifest_path|
            tool = load_tool(manifest_path, store)
            if tool
              tools << tool
              Log.info { "Discovered wasm tool: #{tool.name}" }
            end
          end

          tools
        end

        private def self.load_tool(manifest_path : String, store : Wasmer::Store) : WasmTool?
          manifest = parse_manifest(manifest_path)
          return nil unless manifest

          compiled = compile_module(manifest_path, store)
          return nil unless compiled

          WasmTool.new(manifest, compiled, store)
        rescue ex
          Log.warn(exception: ex) { "Failed to load wasm tool from #{manifest_path}" }
          nil
        end

        private def self.parse_manifest(manifest_path : String) : Manifest?
          json = File.read(manifest_path)
          Manifest.from_json(json)
        rescue ex
          Log.warn(exception: ex) { "Failed to parse manifest: #{manifest_path}" }
          nil
        end

        private def self.compile_module(manifest_path : String, store : Wasmer::Store) : Wasmer::Module?
          wasm_path = manifest_path.sub(/\.json$/, ".wasm")

          unless File.exists?(wasm_path)
            Log.warn { "Wasm file not found for manifest #{manifest_path}: expected #{wasm_path}" }
            return nil
          end

          bytes = File.read(wasm_path).to_slice
          Wasmer.module(store, bytes)
        rescue ex
          Log.warn(exception: ex) { "Failed to compile wasm module: #{manifest_path}" }
          nil
        end
      end
    end
  end
end
