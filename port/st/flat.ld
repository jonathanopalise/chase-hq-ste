OUTPUT_FORMAT("binary")
SECTIONS { . = BASE; .text : { *(.text) *(.data) *(.rodata) } /DISCARD/ : { *(.note*) *(.comment) } }
