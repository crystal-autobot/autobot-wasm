require "json"
require "autobot"

module Autobot
  module Plugins
    module Wasm
      class Manifest
        include JSON::Serializable

        getter name : String
        getter description : String
        getter parameters : ManifestParameters
        getter timeout : Int32 = 30
        getter env : Hash(String, String) = {} of String => String

        def to_tool_schema : Tools::ToolSchema
          properties = {} of String => Tools::PropertySchema
          parameters.properties.each do |key, prop|
            properties[key] = prop.to_property_schema
          end

          Tools::ToolSchema.new(
            properties: properties,
            required: parameters.required
          )
        end
      end

      class ManifestParameters
        include JSON::Serializable

        getter properties : Hash(String, ManifestProperty) = {} of String => ManifestProperty
        getter required : Array(String) = [] of String
      end

      class ManifestProperty
        include JSON::Serializable

        getter type : String = "string"
        getter description : String = ""

        @[JSON::Field(key: "enum")]
        getter enum_values : Array(String)? = nil

        getter minimum : Int64? = nil
        getter maximum : Int64? = nil
        getter items : ManifestProperty? = nil

        def to_property_schema : Tools::PropertySchema
          items_schema = items.try(&.to_property_schema)

          Tools::PropertySchema.new(
            type: type,
            description: description,
            enum_values: enum_values,
            minimum: minimum,
            maximum: maximum,
            items: items_schema
          )
        end
      end
    end
  end
end
