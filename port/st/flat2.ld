
SECTIONS { . = BASE; .text : { *(.text) *(.data) *(.rodata) } /DISCARD/ : { *(.note*) *(.comment) } }
