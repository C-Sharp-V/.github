# Welcome to C#V

C-Sharp-V (C#V for short) is an extension of the C# programming language dedicated to the formal verification of C# programs. It provides a set of tools and libraries to facilitate this verification in the development process, with integration in Visual Studio and command-line extensions to .NET tools.

Traditional code quality tools focus on unit testing to verify the correctness of a program at run time. C#V, on the other hand, allows developers to verify the correctness of their programs at compile time, ensuring that the program meets its specifications before it is even executed. In this context, unit tests that overlap with this verification become redundant and can be removed. What remains are unit tests that verify the part of the code that cannot be easily specified.

## How does this work?

Check out the [Verification](https://github.com/C-Sharp-V/Verification/blob/master/README.md) repository for a detailed explanation of how C#V works. For the curious who just want a quick summary, C#V boils down to the following:

+ The developer writes the code normally but includes extensive documentation to describe what the code expects and what it does: requirements on arguments, guarantees on returned values, and the general state of an object. In the language of [design by contract](https://en.wikipedia.org/wiki/Design_by_contract), these are preconditions, postconditions and invariants. Critically, these are described in the documentation, which means the existing documentation of the .NET runtime, and 3rd-party libraries, can already participate in this process.
+ C#V provides an analyzer that shows how the documentation is interpreted in the IDE in real time, and detects specifications that are not syntactically correct, or impossible to fulfill.
+ At compile time, the code is converted to another language, [Dafny](https://dafny.org), which is a language designed for formal verification. The Dafny compiler then verifies the code against the specifications, and reports any violations as compile-time errors.
+ These errors are translated back to the original C# code, and reported in the IDE as if they were normal compile-time errors.

Note that C#V does not require the developer to learn Dafny, or any other formal verification language. The developer can continue to write code in C#, and only needs to write specifications in the documentation. Another significant point is that the final program is compiled from the original code: C#V does not introduce new attributes, or new generated code. It is a tool that helps the developer write better code, but does not change the code itself.

## What extensive documentation?

C#V uses new documentation tags: `<precondition>`, `<postcondition>` and `<invariant>`. The intent of `<precondition>` is to replace `<exception>` for exceptions thrown when an argument is invalid. `<postcondition>` promises a result, and `<invariant>` specifies the object state with conditions that are true at all times.

The sample code below shows what this looks like:

```csharp
/// <summary>
/// Computes the SHA256 hash of the given data.
/// </summary>
/// <param name="data">The data to hash.</param>
/// <precondition cref="ArgumentNullException" condition="data is not null"><paramref name="data"/> must not be null.</precondition>
/// <postcondition condition="result is not null">The returned value is not null.</postcondition>
/// <postcondition condition="result.Length == 32">The returned value has a length of 32.</postcondition>
public static byte[] ComputeHash(byte[] data)
{
    using var sha256 = SHA256.Create();
    return sha256.ComputeHash(data);
}
```

As you can see, `<precondition>` replaces `<exception>` for argument validation. C#V can also handle `<exception>` tags in the .NET runtime and 3rd-party libraries, translating them seamlessly when it can recognize a pattern in the description. The example above could have used `<exception cref="ArgumentNullException">data must not be null.</exception>` for the same result.

## Demo

A [solution](https://github.com/C-Sharp-V/Demo/blob/master/README.md) with four demo projects demonstrates verification:
+ The [Calendar](https://github.com/C-Sharp-V/Demo/blob/master/Calendar/README.md) project demonstrates the general use of verification.
+ The [Sensor](https://github.com/C-Sharp-V/Demo/blob/master/Sensor/README.md) project demonstrates the support of `double`.
+ The [Bank Account](https://github.com/C-Sharp-V/Demo/blob/master/Bank/README.md) project demonstrates unlimited-precision arithmetic.
+ The [Statistics](https://github.com/C-Sharp-V/Demo/blob/master/Statistics/README.md) project demonstrates loops, verified with loop invariants from the [LoopInvariant](https://github.com/C-Sharp-V/LoopInvariant#readme) package.

Each of them has an ordinary `Debug` and `Release` configuration, and the `Verification` configuration which is a copy of `Debug` with verification enabled.

## New C# features

You will find [the custom C#V compiler](https://github.com/C-Sharp-V/roslyn#cv---roslyn) useful, as it adds the following features to C# which you can use when writing contracts:
+ The `result` keyword, the value returned by a method, in postconditions.
+ The `implies` operator: `a implies b` is `!a || b` but reads better.
+ The `old` operator, the value of an expression when the method was entered, in postconditions.

## Any caveats?

Lots of them!

+ The translation from C# to Dafny is not possible for all C# constructs. See the corresponding section in the [Translation Library](https://github.com/C-Sharp-V/CawdTranslation/blob/master/Doc/CAWD-TranslationLibrary-Specifications.md#unsupported-feature-codes). Fortunately, a [tool](https://github.com/C-Sharp-V/CawdScan/blob/master/README.md) is available to check your code quickly, and to decide whether switching to C#V would work for you or not.
+ Not all plain text parts of the documentation can be understood as preconditions (or postconditions or invariants, for that matter). This means that contracts inferred for the .NET runtime or 3rd-party libraries are weaker than one would hope, possibly too weak to make C#V worth the effort.
+ Verifying a program formally is a resource-intensive task. It can only work for small programs. A large program would have to be structured around many self-contained, loosely connected small parts to be formally verifiable in a reasonable time. Is your program structured like this?

## Setup, configuration and usage

See the [Verification](https://github.com/C-Sharp-V/Verification/blob/master/README.md) repository.

This project uses the [MIT License](https://github.com/C-Sharp-V/.github/blob/main/LICENSE.txt).
