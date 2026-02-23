require "./spec_helper"

describe Autobot::Plugins::WasmPlugin do
  describe "#name" do
    it "returns plugin name" do
      plugin = Autobot::Plugins::WasmPlugin.new
      plugin.name.should eq("wasm")
    end
  end

  describe "#description" do
    it "returns plugin description" do
      plugin = Autobot::Plugins::WasmPlugin.new
      plugin.description.should contain("WebAssembly")
    end
  end

  describe "#version" do
    it "returns plugin version" do
      plugin = Autobot::Plugins::WasmPlugin.new
      plugin.version.should eq("0.1.0")
    end
  end
end
