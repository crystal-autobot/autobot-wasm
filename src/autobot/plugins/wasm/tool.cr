require "json"
require "autobot"
require "wasmer"

module Autobot
  module Plugins
    module Wasm
      Log = ::Log.for("wasm")

      MAX_OUTPUT_SIZE = 50 * 1024 # 50 KB

      class WasmTool < Tools::Tool
        getter manifest : Manifest

        def initialize(@manifest : Manifest, @compiled_module : Wasmer::Module, @store : Wasmer::Store)
        end

        def name : String
          "wasm_#{@manifest.name}"
        end

        def description : String
          @manifest.description
        end

        def parameters : Tools::ToolSchema
          @manifest.to_tool_schema
        end

        def execute(params : Hash(String, JSON::Any)) : Tools::ToolResult
          output = run_wasm(params)
          Tools::ToolResult.success(output)
        rescue ex : TimeoutError
          Tools::ToolResult.error("Wasm tool '#{name}' timed out after #{@manifest.timeout}s")
        rescue ex
          Log.error(exception: ex) { "Wasm tool '#{name}' execution failed" }
          Tools::ToolResult.error("Wasm tool '#{name}' failed: #{ex.message}")
        end

        private def run_wasm(params : Hash(String, JSON::Any)) : String
          params_json = params.to_json

          env = build_wasi_env(params_json)
          imp_obj = env.generate_import_object(@store, @compiled_module)
          instance = Wasmer.new_instance(@compiled_module, imp_obj)

          begin
            run_with_timeout(instance)
          rescue ex
            raise ex unless wasi_success_exit?(ex)
          end

          output = String.new(env.read_stdout)
          truncate_output(output)
        end

        private def build_wasi_env(params_json : String) : Wasmer::Wasi::Environment
          Wasmer::Wasi::StateBuilder.builder(@manifest.name) {
            with_arg(params_json)

            @manifest.env.each do |key, value|
              with_env(key, value)
            end

            with_capture_stdout
          }
        end

        private def run_with_timeout(instance : Wasmer::Instance) : Nil
          done = Channel(Exception?).new(1)
          timeout = @manifest.timeout.seconds

          spawn do
            instance.wasi_start_func.call
            done.send(nil)
          rescue ex
            done.send(ex)
          end

          select
          when result = done.receive
            raise result if result
          when timeout(timeout)
            raise TimeoutError.new
          end
        end

        private def wasi_success_exit?(ex : Exception) : Bool
          message = ex.message || ""
          message.includes?("WASI exited with code: 0")
        end

        private def truncate_output(output : String) : String
          return output if output.bytesize <= MAX_OUTPUT_SIZE

          truncated = output.byte_slice(0, MAX_OUTPUT_SIZE)
          "#{truncated}\n... (output truncated at #{MAX_OUTPUT_SIZE} bytes)"
        end

        class TimeoutError < Exception
        end
      end
    end
  end
end
