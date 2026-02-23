require "./spec_helper"

EXAMPLES_DIR = File.join(__DIR__, "..", "examples", "echo")

describe "Integration: echo wasm tool" do
  describe "discovery" do
    it "discovers the echo tool from examples directory" do
      store = Wasmer.default_engine.new_store
      tools = Autobot::Plugins::Wasm::Discovery.discover(EXAMPLES_DIR, store)
      tools.size.should eq(1)
      tools[0].name.should eq("wasm_echo")
    end
  end

  describe "execution" do
    it "echoes input parameters as JSON" do
      store = Wasmer.default_engine.new_store
      tools = Autobot::Plugins::Wasm::Discovery.discover(EXAMPLES_DIR, store)
      tool = tools[0]

      params = {"message" => JSON::Any.new("hello world")}
      result = tool.execute(params)
      result.success?.should be_true
      result.content.should eq(%({"message":"hello world"}))
    end

    it "returns tool schema matching manifest" do
      store = Wasmer.default_engine.new_store
      tools = Autobot::Plugins::Wasm::Discovery.discover(EXAMPLES_DIR, store)
      tool = tools[0]

      schema = tool.parameters
      schema.required.should eq(["message"])
      schema.properties["message"].type.should eq("string")
    end
  end
end
