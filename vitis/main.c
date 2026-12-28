#include "xil_io.h"
#include "xil_printf.h"
#include "sleep.h"
#define EDGE_BASE 0x40000000U
#define BUTTON_BASE 0x40020000U
#define REG_RISE 0x00U
#define REG_FALL 0x04U
#define REG_FLAGS 0x08U
#define REG_CLEAR 0x0CU
int main(void) {
    unsigned int last_flags=0x100U, last_buttons=0;
    Xil_Out32(EDGE_BASE + REG_CLEAR, 0xffU);
    Xil_Out32(EDGE_BASE + REG_RISE, 0x0fU);
    Xil_Out32(EDGE_BASE + REG_FALL, 0x0fU);
    xil_printf("\r\nCUSTOM AXI EDGE IP: SW0..3 edges; BTN0..3 clear.\r\n");
    for (;;) {
        unsigned int buttons=Xil_In32(BUTTON_BASE) & 0x0fU;
        unsigned int pressed=buttons & ~last_buttons;
        if (pressed) Xil_Out32(EDGE_BASE + REG_CLEAR, pressed);
        last_buttons=buttons;
        unsigned int flags=Xil_In32(EDGE_BASE + REG_FLAGS) & 0x0fU;
        if (flags != last_flags) { xil_printf("Flags = 0x%02x\r\n",flags); last_flags=flags; }
        usleep(1000);
    }
}
