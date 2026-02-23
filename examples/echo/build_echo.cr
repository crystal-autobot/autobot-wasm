require "wasmer"

# Minimal WASI echo program in WAT (WebAssembly Text Format)
# This program reads argv[1] and writes it to stdout via WASI fd_write
wat = <<-WAT
(module
  ;; Import WASI functions
  (import "wasi_snapshot_preview1" "args_sizes_get"
    (func $args_sizes_get (param i32 i32) (result i32)))
  (import "wasi_snapshot_preview1" "args_get"
    (func $args_get (param i32 i32) (result i32)))
  (import "wasi_snapshot_preview1" "fd_write"
    (func $fd_write (param i32 i32 i32 i32) (result i32)))
  (import "wasi_snapshot_preview1" "proc_exit"
    (func $proc_exit (param i32)))

  (memory (export "memory") 1)

  (func $strlen (param $str i32) (result i32)
    (local $len i32)
    (local.set $len (i32.const 0))
    (block $break
      (loop $loop
        (br_if $break (i32.eqz (i32.load8_u (i32.add (local.get $str) (local.get $len)))))
        (local.set $len (i32.add (local.get $len) (i32.const 1)))
        (br $loop)
      )
    )
    (local.get $len)
  )

  (func (export "_start")
    (local $argc i32)
    (local $argv_buf_size i32)
    (local $argv_ptr i32)
    (local $arg1 i32)
    (local $len i32)

    ;; Get args sizes: argc at offset 0, buf_size at offset 4
    (drop (call $args_sizes_get (i32.const 0) (i32.const 4)))
    (local.set $argc (i32.load (i32.const 0)))

    ;; If no args beyond program name, write "no input" and exit
    (if (i32.le_s (local.get $argc) (i32.const 1))
      (then
        ;; Write "no input" to memory at offset 200
        (i32.store (i32.const 200) (i32.const 0x20_6f_6e))    ;; "no "
        (i32.store (i32.const 203) (i32.const 0x75_70_6e_69))  ;; "inpu"
        (i32.store8 (i32.const 207) (i32.const 0x74))          ;; "t"

        ;; iov: ptr=200, len=8
        (i32.store (i32.const 300) (i32.const 200))
        (i32.store (i32.const 304) (i32.const 8))
        (drop (call $fd_write (i32.const 1) (i32.const 300) (i32.const 1) (i32.const 400)))
        (call $proc_exit (i32.const 0))
        return
      )
    )

    ;; Get args: argv pointers at offset 100, buf at offset 500
    (drop (call $args_get (i32.const 100) (i32.const 500)))

    ;; argv[1] pointer is at offset 104
    (local.set $arg1 (i32.load (i32.const 104)))
    (local.set $len (call $strlen (local.get $arg1)))

    ;; iov: ptr=arg1, len=len
    (i32.store (i32.const 300) (local.get $arg1))
    (i32.store (i32.const 304) (local.get $len))

    ;; fd_write(stdout=1, iovs=300, iovs_len=1, nwritten=400)
    (drop (call $fd_write (i32.const 1) (i32.const 300) (i32.const 1) (i32.const 400)))

    (call $proc_exit (i32.const 0))
  )
)
WAT

bytes = Wasmer.wat2wasm(wat)
File.write("echo.wasm", bytes)
puts "Built echo.wasm (#{bytes.size} bytes)"
