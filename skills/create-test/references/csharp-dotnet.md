# C# / .NET — xUnit, NUnit, MSTest

Load when: testing a C# / .NET project with xUnit, NUnit, or MSTest.
Template: `templates/xunit-test.cs`

## Detection and runner

- Manifests/config: `*.csproj`, `*.sln`, `Directory.Build.props`, `.runsettings`, and existing test project folders or `*Tests.cs` files.
- Inspect existing tests for framework (`xUnit`, `NUnit`, `MSTest`), assertion style (built-in, FluentAssertions, Shouldly), mocking library, fixtures, and naming conventions.
- Targeted commands: `dotnet test path/to/Tests.csproj --filter "FullyQualifiedName~UserServiceTest"`; single case: `dotnet test path/to/Tests.csproj --filter "FullyQualifiedName~test_01_CreateUser_ValidData_Succeeds"`.
- Missing SDK/package/config: propose a concrete `dotnet` command or project change and ask permission; never install tools or edit `*.csproj`, `*.sln`, package files, or lock files automatically.

## File layout and naming

- Order: `using` directives → namespace → test class → shared setup/constructor → private helpers → numbered test methods.
- Use `//` metadata comments and underscore-separated test names: `public async Task test_01_CreateUser_ValidData_Succeeds()`.
- xUnit uses `[Fact]` / `[Theory]`; NUnit uses `[Test]` / `[TestCase]`; MSTest uses `[TestMethod]` / `[DataRow]`. Mirror the project's namespace style and nullable annotations.
- Behavior wording defaults to English unless the user requests another language or surrounding code/tests use one.

## Setup, fixtures, and helpers

- Shared setup: xUnit constructor or `IClassFixture<T>` / `ICollectionFixture<T>`; NUnit `[SetUp]` / `[OneTimeSetUp]`; MSTest `[TestInitialize]` / `[ClassInitialize]`.
- One-off setup stays inside that case's Arrange. Give every private helper and helper method a simple one-line comment describing its purpose, e.g. `MakeInput(...)`.
- Use Moq, NSubstitute, or FakeItEasy only when already present in the project.

## Assertions and determinism

- Assert concrete outcomes: `Assert.Equal`, `Assert.True`, `Assert.NotNull`, `Assert.Throws` / `Assert.ThrowsAsync`, or project FluentAssertions/Shouldly equivalents. Never assert only "no error".
- Await async actions, store the result in a variable, and re-query/reload mutated data before asserting.
- Determinism: inject `TimeProvider` or the project's clock abstraction with a fixed timestamp; never depend on real current time or test execution order.

## Integration notes

- Use the project's existing integration setup (for example `WebApplicationFactory`, test server, or test database fixtures); do not provision databases/Docker or run destructive database commands.
- Do not add NuGet packages or edit project/package files without permission.

## Format mapping

| Aspect | xUnit | NUnit | MSTest |
| --- | --- | --- | --- |
| Group | class | `[TestFixture]` class | `[TestClass]` |
| Case | `[Fact]` / `[Theory]` | `[Test]` | `[TestMethod]` |
| Setup | constructor / fixture | `[SetUp]` | `[TestInitialize]` |
| Assertion | `Assert.*` | `Assert.That` / `Assert.*` | `Assert.*` |
| Human title | method name | method name | method name |
| Comment metadata | `// ...` | `// ...` | `// ...` |

## Parameterized tests

- Default to one test per reviewed scenario. For pure input-output matrices, xUnit `[Theory]` / `[InlineData]`, NUnit `[TestCase]`, or MSTest `[DataRow]` is acceptable.
- Keep each row's `TC-NN` traceable in its display name or metadata and preserve the metadata/precondition format; separate reviewed behaviors stay separate test methods.
