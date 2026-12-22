SECTIONS { . = BASE; .text : { *(.text) *(.data) . = ALIGN(4); } .bss : { *(.bss) } BSSEND = .; /DISCARD/ : { *(.note*) *(.comment) } }
