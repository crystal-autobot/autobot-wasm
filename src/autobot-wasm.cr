require "autobot"
require "wasmer"
require "./autobot/plugins/wasm"

module AutobotWasm
  VERSION = "0.1.0"

  Autobot::Plugins::Loader.register(Autobot::Plugins::WasmPlugin.new)
end
