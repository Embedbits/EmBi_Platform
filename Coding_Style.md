# 🧠 Coding Style

> Every company has its own coding style.  
> My coding style originates from standards used in the automotive industry — refined for embedded development — because it is **the most readable and maintainable style** from my point of view.  
> Below is the reasoning behind each rule and how it contributes to clarity and long-term maintainability.

---

## 🔡 Variables

Variables shall use **lower camelCase** naming.  
The variable name **must contain at least three characters**.

This applies to local variables and parameters. A variable at file scope is always `static` and uses the module
prefix: `module_Name` (see Constants).

### ❌ Incorrect
```c
int x, y, z;
for(int i = 0; i < 10; i++) { ... }
```

### ✅ Correct
```c
int loopIndex;
float temperatureCelsius;
uint8_t sensorCount;
```

> 📘 **Why:** Every variable must have a meaningful name.  
> Short, cryptic names destroy readability and make the code difficult to maintain.

---

### ⚠️ External Variables

The existence of `extern` variables shall be **strictly prohibited**.  
If such variable is found, its creator shall be publicly lynched (figuratively 😉).

> 💡 **Reason:**  
> External variables are nearly impossible to trace — you can’t easily tell who writes or reads them.  
> Always encapsulate data behind **getters and setters**.

---

## 🧱 Data Types

Type names start with the **module prefix** in lower case, followed by an underscore and the name in
**UpperCamelCase** (`module_Name_t`), and must **end with `_t`**,  
following the standard naming used in `<stdint.h>` (e.g., `uint8_t`, `uint16_t`, etc.).

### ✅ Example
```c
typedef uint16_t sensor_Temperature_t;
typedef float    sensor_Voltage_t;
typedef uint8_t  sensor_Humidity_t;
```

> 🧩 **Reason:**  
> You will immediately know if an identifier represents a type or a variable.

---

### 🚫 Avoid Generic Built-In Types

Do **not** use plain `uint8_t`, `uint16_t`, etc., directly in your project.  
Instead, define **custom, semantically meaningful typedefs**.

> ✅ This prevents mixing incompatible variables:  
> you can’t accidentally assign a `sensor_Temperature_t` to a `sensor_Humidity_t`.

```c
sensor_Temperature_t temperature = 25;
sensor_Humidity_t    humidity    = 40;
temperature = humidity; // ❌ Compilation error
```

This enforces **type safety** and **reduces debugging time**.

---

## 🧭 Function Names

Function names start with the **module name** in UpperCamelCase, followed by an underscore and the name in
UpperCamelCase parts separated by underscores, usually the action and the object (`Module_Action_Object`).  
Static (private) functions use the same pattern - the **module prefix** clarifies ownership.

### ✅ Example
```c
Rcc_Init()
Rcc_Get_PeriphState()
Gpio_Set_PinStateActive()
```

> 📘 **Why:**  
> It is immediately clear whether an identifier is a variable, function, or type.  
> The module prefix allows you to easily locate the function in the project hierarchy.

---

## ⚙️ Preprocessor Directives

Preprocessor directives and macros must use **UPPER_CASE_WITH_UNDERSCORES**.

### ✅ Example
```c
#define MAX_SENSOR_COUNT   8
#define ENABLE_DEBUG_MODE  1
```

> 📘 **Why:**  
> Upper-case naming immediately tells you that it is a **compile-time symbol**, not a runtime variable.

---

## 📄 File Names

File names use **UpperCamelCase** style.  
Each file name must begin with the **module name**, followed by an underscore and the functionality description.

### ✅ Example
```
Rcc_Config.c
Gpio_Handler.c
Modbus_Transport.c
```

> 🧩 The complete file organization structure is described in a separate wiki page:  
> [📁 File Organization](./File_Organization)

---

## 🗂️ Enumerations

Enumeration types follow the type pattern (`module_Name_t`), the enumerators are **UPPER_CASE** starting with the
module name.

### ✅ Example
```c
typedef enum
{
    GPIO_PIN_LEVEL_LOW = 0u,
    GPIO_PIN_LEVEL_HIGH
}   gpio_PinLevel_t;
```

> 📘 **Why:**  
> Upper-case values distinguish enumeration constants from variables, while `_t` suffix marks the type clearly.

---

## 🧮 Constants

Constants defined in code (not macros) are `static const` variables at file scope: the **module prefix** in lower
case, an underscore and the name in **UpperCamelCase** (`module_Name`), the same as every variable at file scope.

### ✅ Example
```c
static const rcc_TimeoutMs_t rcc_SystemTimeoutMs = 5000u;
static const math_Float_t    math_PiValue        = 3.14159f;
```

> 💡 Prefer `const` over `#define` wherever possible — it provides type checking and scope control.

---

## 🧰 Structs and Unions

Structure types follow the type pattern (`module_Name_t`),  
and their members use **UpperCamelCase** too.

### ✅ Example
```c
typedef struct
{
    uint8_t  DeviceId;
    uint16_t FirmwareVersion;
    float    BatteryVoltage;
}   sensor_DeviceInfo_t;
```

> 📘 **Why:**  
> A member (`deviceInfo.DeviceId`) is immediately distinguished from a local variable or parameter (`deviceId`).

---

## 🔣 Macros and Inline Functions

- Macros (`#define`) → **UPPER_CASE_WITH_UNDERSCORES**  
- Inline helper functions → **`Module_Name`** (same as normal functions)

### ✅ Example
```c
#define ENABLE_INTERRUPTS()   __enable_irq()
#define DISABLE_INTERRUPTS()  __disable_irq()

static inline void Sys_Delay_Ms( sys_TimeMs_t delayTime ) { ... }
```

---

## 💬 Comments and Documentation

Use **Doxygen-style comments** for all public functions, types, and macros.

### ✅ Example
```c
/**
 * \brief Initializes the system clocks
 *
 * \param clockConfig [in]: Clock configuration.
 *
 * \return State of request execution. Returns \ref RCC_REQUEST_OK if request was
 *         success, otherwise returns \ref RCC_REQUEST_ERROR.
 */
rcc_RequestState_t Rcc_Init( rcc_ConfigStruct_t * const clockConfig );
```

> 💡 Keep comments short, precise, and written in **English**.  
> Describe *why* something is done, not *what* is done — the code itself should make that clear.

---

## 🧾 Formatting Rules

| Rule | Description |
|------|--------------|
| Indentation | 4 spaces, never tabs |
| Braces | Allman style (`{` on its own line) |
| Max line length | 120 characters |
| Spaces | Always space after commas, around operators and inside the parentheses of calls, declarations and conditions (`Gpio_Init( void )`, `if( 0u != value )`), no space between `if` / `for` and `(` |
| Conditions | Constant on the left side (`GPIO_REQUEST_OK == retValue`); more conditions one per line, aligned in columns |
| Empty lines | Use to visually separate logical sections |
| Include guards | `#ifndef MODULE_FILENAME_H` format (`GPIO_GPIO_TYPES_H`) |
| Includes order | Self include (`"Gpio.h"`) → files of the module (`"Gpio_Port.h"`, `"Gpio_Types.h"`) → system headers and other modules, each with a short comment |

### ✅ Example
```c
#include "Gpio.h"                           /* Self include                   */
#include "Gpio_Port.h"                      /* Own port file include          */
#include "Gpio_Types.h"                     /* Module types definitions       */
#include <stddef.h>                         /* offsetof                       */
#include "Rcc_Port.h"                       /* RCC handler functionality      */

gpio_RequestState_t Gpio_Set_PinStateActive( gpio_PortId_t portId, gpio_PinId_t pinId, gpio_PinLevel_t pinActiveLevel )
{
    gpio_RequestState_t retValue = GPIO_REQUEST_ERROR;

    if( ( GPIO_PORT_CNT       >  portId         ) &&
        ( GPIO_PIN_ID_CNT     >  pinId          ) &&
        ( GPIO_PIN_LEVEL_HIGH >= pinActiveLevel )    )
    {
        retValue = Gpio_Set_PinLevel( portId, pinId, pinActiveLevel );
    }
    else
    {
        retValue = GPIO_REQUEST_ERROR;
    }

    return ( retValue );
}
```

---

## 🧩 Namespaces and Prefixing

Every module must have a **unique prefix**: the module name, in UpperCamelCase for functions (`Rcc_`, `Gpio_`) and in
lower case for types and variables at file scope (`rcc_`, `gpio_`).  
This ensures function and type names do not collide across the system.

> 📘 **Rule of thumb:**  
> - Prefix = module name  
> - `Module_Name` = function  
> - `module_Name_t` = type  
> - `module_Name` = variable at file scope, lowerCamelCase = local variable and parameter  

Example consistency:
```
Rcc_Init()               function
Rcc_Get_PeriphState()    function
rcc_ConfigStruct_t       type
rcc_RequestState_t       type
rcc_RegBankConfig        static const at file scope
RCC_REQUEST_OK           enumerator
```

---

## ➕ C++ Code

C++ code follows the rules above, except for names inside classes and namespaces - the class or the namespace is the
prefix there:

| Element | Style | Example |
|----------|--------|----------|
| Method, function in a namespace | `Action_Object` or one UpperCamelCase word, **no module prefix** | `Get_Stats()`, `Task()` |
| Private and protected class member | lowerCamelCase | `txQueue` |
| Structure member | UpperCamelCase, the same as in C | `ForwardedCnt` |

### ✅ Example
```cpp
typedef struct
{
    uint32_t ForwardedCnt;
    uint32_t OverflowCnt;
}   crsf_BridgeStats_t;

namespace Crsf
{
    class Bridge
    {
        public:
            void               Task( void );
            crsf_BridgeStats_t Get_Stats( void ) const;

        private:
            crsf_BridgeStats_t bridgeStats;
    };
}

crsf_BridgeStats_t Crsf::Bridge::Get_Stats( void ) const
{
    return ( this->bridgeStats );
}
```

> 📘 **Why:**  
> `Crsf::Bridge::Get_Stats()` already names the module, a prefix in the method name would repeat it.

---

## 🤖 Automatic Check

The build checks the rules with **clang-tidy**: findings are **warnings** in the Debug build and **errors** in the
Release build. Third-party code switches the check off in its own `CMakeLists.txt`. Details, the list of the checked
rules and the requirements: [CMake/CodingStyle/README.md](./CMake/CodingStyle/README.md).

---

## ✅ Summary

| Element | Style | Example |
|----------|--------|----------|
| Local variable, parameter | lowerCamelCase | `loopIndex`, `sensorCount` |
| Variable at file scope | module prefix + UpperCamelCase | `gpio_PeriphConf` |
| Type | module prefix + UpperCamelCase + `_t` | `gpio_PinLevel_t`, `sensor_Temperature_t` |
| Function | Module name + UpperCamelCase parts | `Rcc_Init()`, `Gpio_Set_PinStateActive()` |
| C++ method, function in a namespace | UpperCamelCase parts without module name | `Get_Stats()`, `Task()` |
| C++ private / protected class member | lowerCamelCase | `txQueue` |
| Macro / Define | UPPER_CASE_WITH_UNDERSCORES | `MAX_BUFFER_SIZE` |
| Constant | module prefix + UpperCamelCase | `rcc_SystemTimeoutMs` |
| Struct name | module prefix + UpperCamelCase + `_t` | `sensor_DeviceInfo_t` |
| Struct member | UpperCamelCase | `DeviceId` |
| Enum value | UPPER_CASE with module name | `GPIO_PIN_LEVEL_LOW` |
| File name | UpperCamelCase + underscore | `Gpio_Handler.c` |
