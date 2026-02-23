require "./spec_helper"

describe Autobot::Plugins::Wasm::Discovery do
  describe ".discover" do
    it "returns empty array when directory does not exist" do
      store = Wasmer.default_engine.new_store
      tools = Autobot::Plugins::Wasm::Discovery.discover("/tmp/nonexistent_wasm_dir", store)
      tools.should be_empty
    end

    it "returns empty array for empty directory" do
      dir = File.tempname("wasm_test")
      Dir.mkdir_p(dir)

      begin
        store = Wasmer.default_engine.new_store
        tools = Autobot::Plugins::Wasm::Discovery.discover(dir, store)
        tools.should be_empty
      ensure
        FileUtils.rm_rf(dir)
      end
    end

    it "skips manifest without matching wasm file" do
      dir = File.tempname("wasm_test")
      Dir.mkdir_p(dir)

      manifest = <<-JSON
        {
          "name": "orphan",
          "description": "No wasm file",
          "parameters": {}
        }
      JSON
      File.write(File.join(dir, "orphan.json"), manifest)

      begin
        store = Wasmer.default_engine.new_store
        tools = Autobot::Plugins::Wasm::Discovery.discover(dir, store)
        tools.should be_empty
      ensure
        FileUtils.rm_rf(dir)
      end
    end

    it "skips manifest with invalid JSON" do
      dir = File.tempname("wasm_test")
      Dir.mkdir_p(dir)

      File.write(File.join(dir, "bad.json"), "not valid json")
      File.write(File.join(dir, "bad.wasm"), "not valid wasm")

      begin
        store = Wasmer.default_engine.new_store
        tools = Autobot::Plugins::Wasm::Discovery.discover(dir, store)
        tools.should be_empty
      ensure
        FileUtils.rm_rf(dir)
      end
    end
  end
end
