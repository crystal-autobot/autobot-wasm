require "./spec_helper"

describe Autobot::Plugins::Wasm::Manifest do
  describe ".from_json" do
    it "parses a full manifest" do
      json = <<-JSON
        {
          "name": "string_reverse",
          "description": "Reverse a string",
          "parameters": {
            "properties": {
              "input": { "type": "string", "description": "The string to reverse" }
            },
            "required": ["input"]
          },
          "timeout": 10,
          "env": { "DEBUG": "true" }
        }
      JSON

      manifest = Autobot::Plugins::Wasm::Manifest.from_json(json)
      manifest.name.should eq("string_reverse")
      manifest.description.should eq("Reverse a string")
      manifest.timeout.should eq(10)
      manifest.env.should eq({"DEBUG" => "true"})
      manifest.parameters.properties.size.should eq(1)
      manifest.parameters.required.should eq(["input"])
    end

    it "parses a minimal manifest with defaults" do
      json = <<-JSON
        {
          "name": "echo",
          "description": "Echo input",
          "parameters": {}
        }
      JSON

      manifest = Autobot::Plugins::Wasm::Manifest.from_json(json)
      manifest.name.should eq("echo")
      manifest.timeout.should eq(30)
      manifest.env.should be_empty
      manifest.parameters.properties.should be_empty
      manifest.parameters.required.should be_empty
    end

    it "parses properties with enum values" do
      json = <<-JSON
        {
          "name": "format",
          "description": "Format text",
          "parameters": {
            "properties": {
              "style": {
                "type": "string",
                "description": "Output style",
                "enum": ["json", "csv", "table"]
              }
            },
            "required": ["style"]
          }
        }
      JSON

      manifest = Autobot::Plugins::Wasm::Manifest.from_json(json)
      prop = manifest.parameters.properties["style"]
      prop.type.should eq("string")
      prop.enum_values.should eq(["json", "csv", "table"])
    end

    it "parses array properties with items" do
      json = <<-JSON
        {
          "name": "sum",
          "description": "Sum numbers",
          "parameters": {
            "properties": {
              "numbers": {
                "type": "array",
                "description": "Numbers to sum",
                "items": { "type": "integer" }
              }
            },
            "required": ["numbers"]
          }
        }
      JSON

      manifest = Autobot::Plugins::Wasm::Manifest.from_json(json)
      prop = manifest.parameters.properties["numbers"]
      prop.type.should eq("array")
      if items = prop.items
        items.type.should eq("integer")
      else
        fail "expected items to not be nil"
      end
    end

    it "raises on invalid JSON" do
      expect_raises(JSON::ParseException) do
        Autobot::Plugins::Wasm::Manifest.from_json("not json")
      end
    end

    it "raises on missing required fields" do
      expect_raises(JSON::ParseException) do
        Autobot::Plugins::Wasm::Manifest.from_json(%({"name": "test"}))
      end
    end
  end

  describe "#to_tool_schema" do
    it "converts manifest to tool schema" do
      json = <<-JSON
        {
          "name": "test",
          "description": "Test tool",
          "parameters": {
            "properties": {
              "input": { "type": "string", "description": "Input value" },
              "count": { "type": "integer", "description": "Count", "minimum": 1, "maximum": 100 }
            },
            "required": ["input"]
          }
        }
      JSON

      manifest = Autobot::Plugins::Wasm::Manifest.from_json(json)
      schema = manifest.to_tool_schema

      schema.required.should eq(["input"])
      schema.properties.size.should eq(2)
      schema.properties["input"].type.should eq("string")
      schema.properties["input"].description.should eq("Input value")
      schema.properties["count"].type.should eq("integer")
      schema.properties["count"].minimum.should eq(1)
      schema.properties["count"].maximum.should eq(100)
    end
  end
end
