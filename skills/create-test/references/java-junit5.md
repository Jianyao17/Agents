# Java — JUnit 5

Load when: testing a Java project with JUnit 5 (JUnit Jupiter), with AssertJ or Mockito only when already used.
Template: `templates/junit5-test.java`

## Detection and runner

- Manifests/config: `pom.xml`, `build.gradle` / `build.gradle.kts`, `src/main/java`, `src/test/java`, and existing test classes.
- Inspect existing tests for package layout, assertion library (JUnit, AssertJ, Hamcrest), mocking library, extensions, and naming conventions.
- Targeted commands: Gradle `./gradlew test --tests "com.example.FooTest"`; Maven `mvn -Dtest=FooTest test`; respect `./gradlew` / `./mvnw` wrappers.
- Missing dependency/config: propose a concrete change and ask permission; never install or edit `pom.xml`, `build.gradle*`, or lockfiles automatically.

## File layout and naming

- Order: package → imports → test class → shared setup (`@BeforeEach`) → private helpers → numbered test methods.
- Use `//` metadata comments, `@Test`, and underscore-separated test names: `void test_01_CreateUser_ValidData_Succeeds()`.
- Use underscores between every name segment instead of Java's usual camelCase; add `@DisplayName("TC-01 - ...")` when a readable title helps.
- Behavior wording defaults to English unless the user requests another language or surrounding code/tests use one.

## Setup, fixtures, and helpers

- Shared setup lives in `@BeforeEach` (cleanup in `@AfterEach`) or fixtures; one-off setup stays inside that case's Arrange.
- Give every private helper method (including nested test helpers) a simple one-line comment describing its purpose, e.g. `makeUser(...)`.
- Use Mockito or other mocks only when already in the project's test dependencies.

## Assertions and determinism

- Assert concrete outcomes: `assertEquals`, `assertTrue`, `assertNotNull`, `assertThrows`, `assertIterableEquals`, or project AssertJ equivalents. Never assert only "no error".
- Store the action result in a variable and reload/refresh mutated state before asserting.
- Determinism: inject a `Clock` or fixed time value through the project's existing pattern; never depend on real current time or test order.

## Integration notes

- Use existing project setup (for example Spring Boot test slices or existing test configuration); do not provision databases/Docker or run destructive database commands.
- Do not add dependencies or edit build files without permission.

## Format mapping

| Aspect | JUnit 5 |
| --- | --- |
| Group | class |
| Case | `@Test` method |
| Setup | `@BeforeEach` |
| Assertion | `assertEquals` / AssertJ |
| Human title | `@DisplayName` |
| Comment metadata | `// ...` |

## Parameterized tests

- Default to one test per reviewed scenario. For pure input-output matrices, `@ParameterizedTest` with `@ValueSource`, `@CsvSource`, or `@MethodSource` is acceptable.
- Keep each row's `TC-NN` traceable in display names or metadata and preserve metadata/precondition format; separate reviewed behaviors stay separate `@Test` methods.
