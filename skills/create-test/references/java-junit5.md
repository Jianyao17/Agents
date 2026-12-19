# Java — JUnit 5

Load this reference for Java projects using JUnit 5 (JUnit Jupiter), with AssertJ or Mockito only if already used by the project.

## Detection and runner

- Manifests/config: `pom.xml`, `build.gradle` / `build.gradle.kts`, `src/main/java`, `src/test/java`, and existing test classes.
- Inspect existing tests for package layout, assertion library (JUnit assertions, AssertJ, Hamcrest), mocking library, extensions, and naming conventions.
- Targeted commands:
  - Gradle: `./gradlew test --tests "com.example.FooTest"`
  - Maven: `mvn -Dtest=FooTest test`
  - Respect the Gradle wrapper (`./gradlew`) or Maven wrapper (`./mvnw`) when present.
- If JUnit or a test dependency/config is missing, propose a concrete dependency or runner change and ask permission. Never install or edit `pom.xml`, `build.gradle*`, or lockfiles automatically.

## Conventions

- File layout: package → imports → test class → shared setup (`@BeforeEach`) → private helpers → numbered test methods.
- Use `//` metadata comments, `@Test`, and a numbered method name; add `@DisplayName` when a readable title helps:
  ```java
  // Test Case 01 - <short behavior title>
  //
  // Precondition:
  // 1. <initial condition>
  @Test
  @DisplayName("TC-01 - <behavior sentence>")
  void test01_<Action>_<Condition>_<Outcome>() {
      // Arrange
      // <preparation>

      // Act
      // <action under test>
      var result = ...;

      // Assert
      // <expected result>
      assertEquals(..., result);
  }
  ```
- Follow Java conventions: test methods use camelCase, for example `void test01CreateUserValidDataSucceeds()`, and `@DisplayName("TC-01 - Create user with valid data succeeds")` provides the readable title. If the project uses underscore-separated test names, mirror it. Behavior wording defaults to English unless the user requests another language or the surrounding code uses one.
- Body sections use `// Arrange`, `// Act`, and `// Assert` comments, each followed by a one-line description. Omit Arrange when there is nothing to prepare.
- Shared setup lives in `@BeforeEach` (and `@AfterEach` for cleanup) or fixtures; one-off setup stays inside the test's Arrange. Repeated data creation uses private helper methods (for example `makeUser(...)`) with a one-line comment.
- Assertions are explicit and concrete: `assertEquals`, `assertTrue`, `assertNotNull`, `assertThrows`, `assertIterableEquals`, or AssertJ equivalents already used by the project. Do not assert only "no error".
- Use Mockito or other mocks only when already in the project's test dependencies. Do not add dependencies without permission.
- Determinism: inject a `Clock` or fixed time value through the project's existing pattern where possible. Never depend on real current time or test execution order.
- Integration tests use existing project setup (for example Spring Boot test slices or existing test configuration). Do not provision databases/Docker or run destructive database commands without permission.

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

Default to one test per reviewed scenario. For pure input-output matrices, `@ParameterizedTest` with `@ValueSource`, `@CsvSource`, or `@MethodSource` is acceptable. Keep each row's `TC-NN` traceable in display names or metadata and preserve the metadata/precondition format. If rows represent separate reviewed behaviors, prefer separate `@Test` methods.
