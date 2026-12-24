/*
* Logic Quest (LQ): Task 3A Path Planner with Decryption
*
* Computes the shortest path on the Logic Quest arena (nodes N1..N36), with the
* line weights of Figure 1 on the Task 3A page: straight line 5, ring arcs
* 7 / 11 / 15 / 19 (inner ring to outermost ring), wavy line N1-N36 100.
* Same structure as the EcoMender Bot (EB) Task 2B path planner.
*
* Inputs : current_node, next_node, is_encrypted
*   current_node     : where the bot is, 1..36. The path starts here.
*                      At the first location the bot is in the start box, N35.
*   is_encrypted = 0 : next_node is a node number.
*                      Path: current_node -> next_node.
*   is_encrypted = 1 : next_node is the 8-byte encrypted code, encrypted with
*                      PRESENT-80.
*                      Path: current_node -> the drop node in the block.
*
* Decrypted code (8 bytes, byte 0 first):
*   byte 0     : done flag (1 = last block: no pick-up after this drop)
*   byte 1..5  : message, 5 ASCII characters (0x00 = no character)
*   byte 6     : next pick-up node 1..36 (not used when the done flag is 1)
*   byte 7     : drop node 1..36 for this block
*   e.g. message "HELLO", drop at N26, then pick up at N12
*        -> 00 48 45 4C 4C 4F 0C 1A = 0048454C4C4F0C1A
*
* Outputs:
*   is_encrypted = 0 : the path from current_node to next_node.
*   is_encrypted = 1 : the message (message[]) and the path from current_node
*                      to the drop node. When the done flag is 0, the inputs
*                      for the next run are written too:
*                          IS_ENCRYPTED = 0
*                          CURRENT_NODE = the drop node
*                          NEXT_NODE    = the next pick-up node
*                      When the done flag is 1, the inputs are left as they are.
*
* Output (PC), read by test.sh line by line:
*   is_encrypted = 0     is_encrypted = 1, done = 0     is_encrypted = 1, done = 1
*   35                   Message : HELLO                Message : BYE
*   ...                  7                              7
*   7                    ...                            ...
*                        26                             26
*                        Next current_node : 26         Done
*                        Next next_node : 12
*   The path is one node per line, first node first. The message line shows
*   the non-zero message bytes as characters. The code at the end of main
*   prints all of this from message[], path_planned[], idx and the inputs
*   written for the next run.
*
* Debug prints: start every debug line with "dbg:" (see Functions Usage
*   below). test.sh and the evaluator skip the lines that start with "dbg:".
*   Any other extra line counts as part of your output and makes it wrong.
*
* PRESENT-80 (the cipher used for the encrypted codes):
*   block 64 bits, key 80 bits = A1 B2 C3 D4 E5 F6 07 18 29 3A (PRESENT_KEY_* below),
*   31 rounds. See the Task 3A page for the full description of the encryption;
*   your program has to do the reverse.
*
* Data memory ranges (used on the RISC-V CPU, Task 3B):
*   0x02000000 .. 0x0200000F : inputs
*   0x02000010 .. 0x0200001F : outputs (0x0200001C = CPU_DONE)
*   0x02000020 and up        : working memory, stack at the top
*
* Inputs  : ENCRYPTED_HI (0x02000000)  encrypted block, bytes 0..3 (first 8 hex digits)
*           ENCRYPTED_LO (0x02000004)  encrypted block, bytes 4..7 (last 8 hex digits)
*           IS_ENCRYPTED (0x02000008)  0 or 1                            } written for
*           NEXT_NODE    (0x0200000C)  next node, when IS_ENCRYPTED = 0   } the next run
*           CURRENT_NODE (0x0200000D)  current node (where the bot is)    } when done = 0
* Outputs : MESSAGE_0..4 (0x02000010 .. 0x02000014)  message, block bytes 1..5
*           NODE_POINT   (0x02000018)  every node of the path, written in order
*           CPU_DONE     (0x0200001C)  = 1 when finished
*
* Make sure you don't change anything outside the "Add your code here" sections.
*/

#include <stdlib.h>
#include <stdbool.h>
#include <stdint.h>
#include <limits.h>

// PRESENT-80 key: A1 B2 C3 D4 E5 F6 07 18 29 3A
#define PRESENT_KEY_HI  0xA1B2C3D4   // key bits 79..48
#define PRESENT_KEY_MID 0xE5F60718   // key bits 47..16
#define PRESENT_KEY_LO  0x293A       // key bits 15..0

#ifdef __linux__ // for host pc

    #include <stdio.h>

    void _put_byte(char c) { putchar(c); }

    void _put_str(char *str) {
        while (*str) {
            _put_byte(*str++);
        }
    }

    void print_output(uint8_t num) {
        if (num == 0) {
            putchar('0'); // if the number is 0, directly print '0'
            _put_byte('\n');
            return;
        }

        // convert the integer to a string
        char buffer[20];
        uint8_t index = 0;

        while (num > 0) {
            buffer[index++] = '0' + num % 10; // convert the last digit to its character representation
            num /= 10;                        // move to the next digit
        }
        // print the characters in reverse order (from right to left)
        while (index > 0) { putchar(buffer[--index]); }
        _put_byte('\n');
    }

    void _put_value(uint8_t val) { print_output(val); }

    // print a 32-bit value as 8 hex digits and a newline (e.g. the decrypted block)
    void _put_hex(uint32_t val) { printf("%08X\n", (unsigned int)val); }

    // read 16 hex digits into two 32-bit words, returns 0 if the text is not 16 hex digits
    int read_block(const char *hex, uint32_t *hi, uint32_t *lo) {
        uint32_t word[2] = { 0, 0 };
        if (hex[0] == '0' && (hex[1] == 'x' || hex[1] == 'X')) hex += 2;
        for (int n = 0; n < 16; n++) {
            char c = hex[n];
            uint32_t d;
            if      (c >= '0' && c <= '9') d = c - '0';
            else if (c >= 'a' && c <= 'f') d = c - 'a' + 10;
            else if (c >= 'A' && c <= 'F') d = c - 'A' + 10;
            else return 0;
            word[n >> 3] = (word[n >> 3] << 4) | d;
        }
        if (hex[16] != '\0') return 0;
        *hi = word[0];
        *lo = word[1];
        return 1;
    }

    /*
     * On the PC there is no data memory at 0x02000000, so MEM32(address) is a
     * normal array (one entry per 32-bit word). On the CPU it is the real
     * data memory. Either way, MEM32(0x02000020) reads the same place.
     */
    static uint32_t pc_data_mem[128];
    #define MEM32(addr)  (pc_data_mem[((addr) - 0x02000000u) >> 2])

#else  // for the test device

    void _put_byte(char c) { }
    void _put_value(uint8_t val) { }
    void _put_hex(uint32_t val) { }
    void _put_str(char *str) { }

    #define MEM32(addr)  (*(volatile uint32_t *)(addr))

#endif

/*
Functions Usage

To print while debugging, use the functions below, not printf().
On the PC they print. On the CPU they are empty, so they cost nothing there
and the same file still builds with generatehex.sh.

for a character: _put_byte('A');                        (putchar() on the PC)
for newline:     _put_byte('\n');
for string:      _put_str("your string here");
for number:      _put_value(your_number_here);           0 to 255, then a newline
for 32 bits:     _put_hex(your_32_bit_value_here);       8 hex digits, then a newline

Start every debug line with "dbg:" and end it with a newline (_put_value
and _put_hex end the line for you). test.sh and the evaluator skip the
lines that start with "dbg:", so these prints can stay in the file you
submit. Any other line you print counts as part of your output (see
"Output (PC)" at the top) and makes it wrong.

Examples:
        _put_str("dbg: start_point = ");     _put_value(start_point);
        _put_str("dbg: end_point = ");       _put_value(end_point);
        _put_str("dbg: ENCRYPTED_HI = ");    _put_hex(ENCRYPTED_HI);    // encrypted block, bytes 0..3
        _put_str("dbg: ENCRYPTED_LO = ");    _put_hex(ENCRYPTED_LO);    // encrypted block, bytes 4..7
        _put_str("dbg: first character = "); _put_byte(message[0]); _put_byte('\n');
        _put_str("dbg: Hello World!\n");

*/

// Custom Functions

// ############# Add your code here #############

#pragma GCC optimize ("Os,no-move-loop-invariants,no-tree-loop-im,no-tree-switch-conversion,no-jump-tables")
#define SB(x) ((((x) & 8u) ? 0x21748FE3u : 0xDA09B65Cu) >> (((x) & 7u) << 2) & 15u)
#define ISB(x) ((((x) & 8u) ? 0xA970364Bu : 0xD21C8FE5u) >> (((x) & 7u) << 2) & 15u)
// ##############################################

// main function
int main(int argc, char const *argv[]) {

    #ifdef __linux__

        if (argc < 4) {
            _put_str("usage: ./Path_Planner_Dec <current_node> <next_node> <is_encrypted>\n");
            _put_str("       current_node     : where the bot is, e.g. 35 (the start box)\n");
            _put_str("       is_encrypted = 0 : next_node is a node number, e.g. 7\n");
            _put_str("       is_encrypted = 1 : next_node is the encrypted code, 16 hex digits\n");
            return 1;
        }
        uint8_t  CURRENT_NODE        = atoi(argv[1]);
        uint8_t  IS_ENCRYPTED        = atoi(argv[3]);
        uint8_t  NEXT_NODE           = 0;
        uint32_t ENCRYPTED_HI        = 0;
        uint32_t ENCRYPTED_LO        = 0;
        if (IS_ENCRYPTED) {
            if (!read_block(argv[2], &ENCRYPTED_HI, &ENCRYPTED_LO)) {
                _put_str("with is_encrypted = 1, next_node must be exactly 16 hex digits\n");
                return 1;
            }
        }
        else {
            NEXT_NODE = atoi(argv[2]);
        }
        uint8_t MESSAGE_0           = 0;
        uint8_t MESSAGE_1           = 0;
        uint8_t MESSAGE_2           = 0;
        uint8_t MESSAGE_3           = 0;
        uint8_t MESSAGE_4           = 0;
        uint8_t NODE_POINT          = 0;
        uint8_t CPU_DONE            = 0;

    #else
        // Address value of variables are updated for RISC-V Implementation
        // inputs: 0x02000000 .. 0x0200000F
        #define ENCRYPTED_HI        (* (volatile uint32_t * ) 0x02000000)
        #define ENCRYPTED_LO        (* (volatile uint32_t * ) 0x02000004)
        #define IS_ENCRYPTED        (* (volatile uint8_t  * ) 0x02000008)
        #define NEXT_NODE           (* (volatile uint8_t  * ) 0x0200000c)
        #define CURRENT_NODE        (* (volatile uint8_t  * ) 0x0200000d)
        // outputs: 0x02000010 .. 0x0200001F
        #define MESSAGE_0           (* (volatile uint8_t  * ) 0x02000010)
        #define MESSAGE_1           (* (volatile uint8_t  * ) 0x02000011)
        #define MESSAGE_2           (* (volatile uint8_t  * ) 0x02000012)
        #define MESSAGE_3           (* (volatile uint8_t  * ) 0x02000013)
        #define MESSAGE_4           (* (volatile uint8_t  * ) 0x02000014)
        #define NODE_POINT          (* (volatile uint8_t  * ) 0x02000018)
        #define CPU_DONE            (* (volatile uint8_t  * ) 0x0200001c)

    #endif

    // read once here: for the next run, the program may write IS_ENCRYPTED = 0
    uint8_t is_encrypted = IS_ENCRYPTED;

    // the message: bytes 1..5 of the decrypted block (0x00 = no character)
    uint8_t message[5] = { 0, 0, 0, 0, 0 };

    // array to store the planned path
    uint8_t path_planned[40];
    // index to keep track of the path_planned array
    uint8_t idx = 0;

    uint8_t start_point = CURRENT_NODE;   // where the bot is
    uint8_t end_point   = 0;              // where the bot goes

    // ############# Add your code here #############

    uint32_t ph = 0, pl = 0;
    if (is_encrypted) {
        /* K32 for the supplied fixed key. Earlier keys are generated by
         * the inverse schedule, so no round-key array or forward pass is needed. */
        uint32_t kh = 0x396CEC47u, km = 0x603521D0u, kl = 0xD508u;
        uint32_t hi = ENCRYPTED_HI, lo = ENCRYPTED_LO;
        uint32_t a, b, c;
        int round;
        hi ^= kh;
        lo ^= km;
        for (round = 31; round > 0; --round) {
            uint32_t yh = 0, yl = 0;
            for (uint32_t i = 0; i < 64; ++i) {
                uint32_t p = ((i & 3) << 4) | (i >> 2);
                uint32_t bit = (((p < 32) ? lo : hi) >> (p & 31)) & 1;
                if (i < 32) yl |= bit << i;
                else yh |= bit << (i & 31);
            }
            hi = 0;
            lo = 0;
            for (uint32_t i = 0; i < 32; i += 4) {
                hi |= ISB((yh >> i) & 15u) << i;
                lo |= ISB((yl >> i) & 15u) << i;
            }
            km ^= (uint32_t)round >> 1;
            kl ^= ((uint32_t)round & 1) << 15;
            kh = (kh & 0x0FFFFFFFu) | (ISB(kh >> 28) << 28);
            a = (kh << 19) | (km >> 13);
            b = (km << 19) | (kl << 3) | (kh >> 29);
            c = (kh >> 13) & 65535u;
            kh = a; km = b; kl = c;
            hi ^= kh;
            lo ^= km;
        }
        ph = hi;
        pl = lo;
    }
    end_point = is_encrypted ? (uint8_t)pl : NEXT_NODE;

    /* Routing for the fixed arena. For each current node, two immediate
     * bit masks encode the index (0..3) of the next neighbor toward each
     * destination. Neighbors are ordered by node number, six bits each.
     * Choices were derived from the 37 weighted edges and verified for
     * all 36 x 36 start/destination pairs. Ties use the smaller neighbor.
     * No graph, distance array, or routing table is read from memory. */
    uint32_t count=0;
    for(uint32_t v=start_point;;) {
        path_planned[count++]=(uint8_t)v;
        if(v==end_point) break;
uint32_t low,high;
low=end_point<=32 ? (v==1u ? 0xDFFFCFD0u : v==2u ? 0x00000000u : v==3u ? 0x00000000u : v==4u ? 0x00000002u : v==5u ? 0x20007240u : v==6u ? 0x00000004u : v==7u ? 0x00000200u : v==8u ? 0x00060D00u : v==9u ? 0x00000800u : v==10u ? 0x00000000u : v==11u ? 0x00000900u : v==12u ? 0x00000000u : v==13u ? 0xE8000000u : v==14u ? 0x68001000u : v==15u ? 0x6800300Au : v==16u ? 0xFFFE7FFFu : v==17u ? 0x00000000u : v==18u ? 0x00000000u : v==19u ? 0x00020000u : v==20u ? 0x00100000u : v==21u ? 0x00000000u : v==22u ? 0x00000000u : v==23u ? 0x01200000u : v==24u ? 0x00000000u : v==25u ? 0xFEDFFFFFu : v==26u ? 0xFC9E7FFFu : v==27u ? 0x00800000u : v==28u ? 0x97FF8FF5u : v==29u ? 0x049E7FFFu : v==30u ? 0x00000000u : v==31u ? 0x00000000u : v==32u ? 0x17FFEFFFu : v==33u ? 0x00000000u : v==34u ? 0x00000000u : v==35u ? 0xDFFF8D80u : v==36u ? 0x00000000u : 0u) : (v==1u ? 0x0000000Au : v==2u ? 0x00000000u : v==3u ? 0x00000000u : v==4u ? 0x00000000u : v==5u ? 0x00000005u : v==6u ? 0x00000000u : v==7u ? 0x00000000u : v==8u ? 0x00000000u : v==9u ? 0x00000000u : v==10u ? 0x00000000u : v==11u ? 0x00000000u : v==12u ? 0x00000000u : v==13u ? 0x00000007u : v==14u ? 0x00000007u : v==15u ? 0x00000007u : v==16u ? 0x0000000Fu : v==17u ? 0x00000000u : v==18u ? 0x00000000u : v==19u ? 0x00000000u : v==20u ? 0x00000000u : v==21u ? 0x00000000u : v==22u ? 0x00000000u : v==23u ? 0x00000000u : v==24u ? 0x00000000u : v==25u ? 0x0000000Fu : v==26u ? 0x0000000Fu : v==27u ? 0x00000000u : v==28u ? 0x00000008u : v==29u ? 0x00000008u : v==30u ? 0x00000001u : v==31u ? 0x00000002u : v==32u ? 0x00000008u : v==33u ? 0x00000000u : v==34u ? 0x00000000u : v==35u ? 0x00000002u : v==36u ? 0x00000000u : 0u);
high=end_point<=32 ? (v==1u ? 0x00000024u : v==2u ? 0x00000000u : v==3u ? 0x00000000u : v==4u ? 0x68007000u : v==5u ? 0xDFFF8D80u : v==6u ? 0x00000000u : v==7u ? 0x60007000u : v==8u ? 0xDFF98000u : v==9u ? 0x00000000u : v==10u ? 0x00000000u : v==11u ? 0x00060000u : v==12u ? 0x00000000u : v==13u ? 0x00000000u : v==14u ? 0x97FFCFD0u : v==15u ? 0x00000000u : v==16u ? 0x00000000u : v==17u ? 0x00000000u : v==18u ? 0x00000000u : v==19u ? 0x00000000u : v==20u ? 0xDFE18000u : v==21u ? 0x00000000u : v==22u ? 0x00000000u : v==23u ? 0xFE9E7FFFu : v==24u ? 0x00000000u : v==25u ? 0x00000000u : v==26u ? 0x00000000u : v==27u ? 0xFB618000u : v==28u ? 0x00000000u : v==29u ? 0xE8000000u : v==30u ? 0xDFE18000u : v==31u ? 0x2000724Au : v==32u ? 0x00000000u : v==33u ? 0x00000000u : v==34u ? 0x00000000u : v==35u ? 0x00000000u : v==36u ? 0x00000000u : 0u) : (v==1u ? 0x00000008u : v==2u ? 0x00000000u : v==3u ? 0x00000000u : v==4u ? 0x00000007u : v==5u ? 0x00000002u : v==6u ? 0x00000000u : v==7u ? 0x00000007u : v==8u ? 0x00000006u : v==9u ? 0x00000000u : v==10u ? 0x00000000u : v==11u ? 0x00000000u : v==12u ? 0x00000000u : v==13u ? 0x00000000u : v==14u ? 0x00000000u : v==15u ? 0x00000000u : v==16u ? 0x00000000u : v==17u ? 0x00000000u : v==18u ? 0x00000000u : v==19u ? 0x00000000u : v==20u ? 0x00000006u : v==21u ? 0x00000000u : v==22u ? 0x00000000u : v==23u ? 0x0000000Fu : v==24u ? 0x00000000u : v==25u ? 0x00000000u : v==26u ? 0x00000000u : v==27u ? 0x00000007u : v==28u ? 0x00000000u : v==29u ? 0x00000007u : v==30u ? 0x00000006u : v==31u ? 0x00000005u : v==32u ? 0x00000000u : v==33u ? 0x00000000u : v==34u ? 0x00000000u : v==35u ? 0x00000000u : v==36u ? 0x00000000u : 0u);
uint32_t shift=(end_point-1u)&31u;
uint32_t choice=((low>>shift)&1u)|(((high>>shift)&1u)<<1);
uint32_t neighbors=v==1u ? 0x00906144u : v==2u ? 0x00000004u : v==3u ? 0x00000006u : v==4u ? 0x0000E081u : v==5u ? 0x000081C1u : v==6u ? 0x000000C1u : v==7u ? 0x0000F285u : v==8u ? 0x000142C5u : v==9u ? 0x0000030Bu : v==10u ? 0x00000007u : v==11u ? 0x00013248u : v==12u ? 0x00000009u : v==13u ? 0x0000078Eu : v==14u ? 0x0000F344u : v==15u ? 0x00000387u : v==16u ? 0x000005D1u : v==17u ? 0x00000010u : v==18u ? 0x00000013u : v==19u ? 0x0000048Bu : v==20u ? 0x0001B548u : v==21u ? 0x00000014u : v==22u ? 0x00000019u : v==23u ? 0x0001A650u : v==24u ? 0x0000001Bu : v==25u ? 0x000005D6u : v==26u ? 0x00000757u : v==27u ? 0x0001D614u : v==28u ? 0x0000081Fu : v==29u ? 0x000206DAu : v==30u ? 0x0002384Du : v==31u ? 0x0002389Cu : v==32u ? 0x0000075Cu : v==33u ? 0x0000001Eu : v==34u ? 0x0000001Fu : v==35u ? 0x000007DEu : v==36u ? 0x00000001u : 0u;
v=(neighbors>>(((choice<<2)+(choice<<1))))&63u;
    }
    idx=(uint8_t)count;
    {
        message[0] = (uint8_t)(ph >> 16);
        message[1] = (uint8_t)(ph >> 8);
        message[2] = (uint8_t)ph;
        message[3] = (uint8_t)(pl >> 24);
        message[4] = (uint8_t)(pl >> 16);
        if (is_encrypted && (ph >> 24) == 0) {
            IS_ENCRYPTED = 0;
            CURRENT_NODE = (uint8_t)pl;
            NEXT_NODE = (uint8_t)(pl >> 8);
        }
    }
    // ##############################################

    // the message bytes are written into data memory (encrypted block only).
    if (is_encrypted) {
        MESSAGE_0 = message[0];
        MESSAGE_1 = message[1];
        MESSAGE_2 = message[2];
        MESSAGE_3 = message[3];
        MESSAGE_4 = message[4];
    }
    // the node values are written into data memory sequentially.
    for (int i = 0; i < idx; ++i) {
        NODE_POINT = path_planned[i];
    }
    // Path Planning Computation Done Flag
    CPU_DONE = 1;

    #ifdef __linux__    // for host pc: the output test.sh reads (see "Output (PC)" at the top)

        if (is_encrypted) {
            _put_str("Message : ");
            for (int i = 0; i < 5; ++i) {
                if (message[i]) _put_byte(message[i]);
            }
            _put_byte('\n');
        }
        for (int i = 0; i < idx; ++i) {
            _put_value(path_planned[i]);
        }
        if (is_encrypted) {
            if (IS_ENCRYPTED == 0) {            // the inputs written for the next run
                _put_str("Next current_node : ");
                _put_value(CURRENT_NODE);
                _put_str("Next next_node : ");
                _put_value(NEXT_NODE);
            }
            else {
                _put_str("Done\n");
            }
        }

    #endif

    return 0;
}
