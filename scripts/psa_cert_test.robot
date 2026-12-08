*** Settings ***
Suite Setup                   Setup
Suite Teardown                Teardown
Test Teardown                 Test Teardown
Resource                      ${RENODEKEYWORDS}

*** Variables ***
${UART}                       sysbus.uart0
${REPL}                       ${CURDIR}/atsame70q21b.repl
${ELF}                        ${CURDIR}/psa-arch-tests-crypto.elf

*** Test Cases ***
Should Pass ARM PSA Certification Suite
    Execute Command           mach create "psa-cert"
    Execute Command           machine LoadPlatformDescription @${REPL}
    Create Terminal Tester    ${UART}    defaultPauseEmulation=true
    Execute Command           sysbus LoadELF @${ELF}

    Start Emulation

    Wait For Line On Uart     TOTAL TESTS
    Wait For Line On Uart     TOTAL FAILED    : 0
    Wait For Line On Uart     TOTAL SIM ERROR : 0
