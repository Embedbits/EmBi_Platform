/**
 * \author Mr.Nobody
 * \file IntegrationTesting_CoreArmv6m.c
 * \ingroup IntegrationTesting
 * \brief Integration testing on target - halts of the core by the debug probe, Cortex-M0 / Cortex-M0+ (AB#2607).
 *
 * The debug registers of ARMv6-M (DFSR, DHCSR) are accessible only by the debugger (DAP), the core cannot detect a
 * halt by the probe. The functions do not wait, the marker \ref integrationTesting_CoreNoHaltDetection in the
 * firmware selects the polling of the mailbox by probe-rs read on the host (IntegrationTesting_Run.cmake) - the
 * session is not a probe trace session, the framework does not call the waits for the halts.
 */

#if defined(__ARM_ARCH_6M__)

/* ============================= INCLUDES =================================== */
#include "IntegrationTesting_Core.h"        /* Self include                   */
#include "stdint.h"                         /* Standard types                 */
/* ============================= TYPEDEFS =================================== */

/* ======================= FORWARD DECLARATIONS ============================= */

/* ========================= SYMBOLIC CONSTANTS ============================= */

/* ============================== MACROS ==================================== */

/* ========================= EXPORTED VARIABLES ============================= */

/** Marker of a core without detection of a halt - its symbol selects the polling by probe-rs read on the host */
volatile const uint32_t integrationTesting_CoreNoHaltDetection = 1u;

/* ========================== LOCAL VARIABLES =============================== */

/* ======================== EXPORTED FUNCTIONS ============================== */

/**
 * \brief Clears the sticky flag of a halt of the core by the debugger - no flag on ARMv6-M.
 */
void IntegrationTesting_Core_ClearHalted( void )
{
    /* The read keeps the marker in the linked firmware */
    (void)integrationTesting_CoreNoHaltDetection;
}


/**
 * \brief Waits for a halt of the core by the probe - not detectable on ARMv6-M, returns at once.
 *
 * \param waitLoops [in]: Longest wait [loop passes], not used
 */
void IntegrationTesting_Core_WaitHalted( uint32_t waitLoops )
{
    (void)waitLoops;
}

/* ========================== LOCAL FUNCTIONS =============================== */

/* =============================== TASKS ==================================== */

#endif /* __ARM_ARCH_6M__ */
