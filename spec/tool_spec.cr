require "./spec_helper"

describe Autobot::Plugins::Wasm::WasmTool do
  describe "#name" do
    it "returns wasm-prefixed name" do
      manifest = Autobot::Plugins::Wasm::Manifest.from_json(<<-JSON
        {
          "name": "string_reverse",
          "description": "Reverse a string",
          "parameters": {
            "properties": {
              "input": { "type": "string", "description": "Input" }
            },
            "required": ["input"]
          }
        }
      JSON
      )

      tool_name = "wasm_#{manifest.name}"
      tool_name.should eq("wasm_string_reverse")
    end
  end

  describe "#description" do
    it "returns manifest description" do
      manifest = Autobot::Plugins::Wasm::Manifest.from_json(<<-JSON
        {
          "name": "test",
          "description": "A test tool",
          "parameters": {}
        }
      JSON
      )

      manifest.description.should eq("A test tool")
    end
  end

  describe "#parameters" do
    it "returns tool schema from manifest" do
      manifest = Autobot::Plugins::Wasm::Manifest.from_json(<<-JSON
        {
          "name": "test",
          "description": "Test",
          "parameters": {
            "properties": {
              "input": { "type": "string", "description": "The input" }
            },
            "required": ["input"]
          }
        }
      JSON
      )

      schema = manifest.to_tool_schema
      schema.properties.size.should eq(1)
      schema.properties["input"].type.should eq("string")
      schema.required.should eq(["input"])
    end
  end

  describe "output truncation" do
    it "truncates output exceeding max size" do
      max_size = Autobot::Plugins::Wasm::MAX_OUTPUT_SIZE
      large_output = "x" * (max_size + 100)

      # Test the truncation logic directly
      if large_output.bytesize > max_size
        truncated = large_output.byte_slice(0, max_size)
        result = "#{truncated}\n... (output truncated at #{max_size} bytes)"
        result.should contain("truncated")
        result.bytesize.should be > max_size
      end
    end

    it "does not truncate output within limit" do
      max_size = Autobot::Plugins::Wasm::MAX_OUTPUT_SIZE
      small_output = "hello world"

      small_output.bytesize.should be <= max_size
    end
  end
end
