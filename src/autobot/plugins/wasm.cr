require "autobot"
require "wasmer"
require "./wasm/manifest"
require "./wasm/tool"
require "./wasm/discovery"

module Autobot
  module Plugins
    class WasmPlugin < Plugin
      WASM_DIR = "wasm"

      def name : String
        "wasm"
      end

      def description : String
        "WebAssembly plugin - run WASM tools via WASI"
      end

      def version : String
        AutobotWasm::VERSION
      end

      def setup(context : PluginContext) : Nil
        wasm_dir = File.join(context.workspace.to_s, WASM_DIR)
        store = Wasmer.default_engine.new_store

        tools = Wasm::Discovery.discover(wasm_dir, store)
        tools.each do |tool|
          context.tool_registry.register(tool)
        end

        Wasm::Log.info { "Registered #{tools.size} wasm tool(s)" }
      end
    end
  end
end
