# Source of truth: src/main/resources/openapi.yaml (Swagger Petstore - OpenAPI 3.0, v1.0.27)
#
# Security (per spec):
#   - No /user operation declares a `petstore_auth` or `api_key` security requirement.
#     POST /user, PUT /user/{username} and DELETE /user/{username} are described as
#     "This can only be done by the logged in user", so the Background establishes a
#     login session via GET /user/login. Authentication-failure coverage for this
#     resource is therefore the login flow itself (400 Invalid username/password supplied).
#
# SPEC GAP: `POST /user/createWithArray` is NOT defined in openapi.yaml (only the unused
# `components.requestBodies.UserArray` remains). Its scenarios mirror `createWithList`
# and are tagged @spec-gap @wip so they are excluded from default runs (`--tags "not @wip"`)
# until the operation is added to the spec.

@user
Feature: User resource
  As a Petstore API client
  I want to register, authenticate and manage users
  So that customers can hold accounts in the store

  Background:
    Given the Petstore API is reachable at the configured base URL
    And the request header "Accept" is "application/json"
    And a user exists with:
      """json
      {
        "id": 1,
        "username": "user1",
        "firstName": "John",
        "lastName": "James",
        "email": "john@email.com",
        "password": "12345",
        "phone": "12345",
        "userStatus": 1
      }
      """
    And I am logged in as "user1" with password "12345"

  # ---------------------------------------------------------------------------
  # POST /user  (operationId: createUser)
  # Responses: 200 User
  # ---------------------------------------------------------------------------

  @createUser @smoke @happy-path
  Scenario: Create a user
    When I send a "POST" request to "/user" with JSON body:
      """json
      {
        "id": 10,
        "username": "theUser",
        "firstName": "John",
        "lastName": "James",
        "email": "john@email.com",
        "password": "12345",
        "phone": "12345",
        "userStatus": 1
      }
      """
    Then the response status code should be 200
    And the response body should match the "User" schema
    And the response JSON field "id" should be 10
    And the response JSON field "username" should be "theUser"
    And the response JSON field "email" should be "john@email.com"
    And the response JSON field "userStatus" should be 1

  @createUser @happy-path
  Scenario: Create a user using an XML request body
    Given the request header "Content-Type" is "application/xml"
    And the request header "Accept" is "application/xml"
    When I send a "POST" request to "/user" with body:
      """xml
      <user>
        <id>11</id>
        <username>xmlUser</username>
        <firstName>Xml</firstName>
        <lastName>User</lastName>
        <email>xml@email.com</email>
        <password>12345</password>
        <phone>12345</phone>
        <userStatus>1</userStatus>
      </user>
      """
    Then the response status code should be 200
    And the response header "Content-Type" should contain "application/xml"
    And the response XML element "/user/username" should be "xmlUser"

  @createUser @negative
  Scenario Outline: Create a user with an invalid request body (<case>)
    When I send a "POST" request to "/user" with JSON body:
      """json
      <body>
      """
    Then the response status code should not be 200

    Examples:
      | case                          | body                                            |
      | malformed JSON                | {"username": "broken",                          |
      | "id" is not an integer        | {"id": "abc", "username": "badId"}              |
      | "userStatus" is not an int32  | {"id": 12, "username": "bad", "userStatus": "x"} |

  @createUser @boundary
  Scenario Outline: Create a user with boundary numeric values (<case>)
    When I send a "POST" request to "/user" with JSON body:
      """json
      {
        "id": <id>,
        "username": "boundary-<case>",
        "userStatus": <userStatus>
      }
      """
    Then the response status code should be <status>

    Examples:
      | case             | id                  | userStatus  | status |
      | int64-max-id     | 9223372036854775807 | 1           | 200    |
      | int32-max-status | 13                  | 2147483647  | 200    |
      | int32-min-status | 14                  | -2147483648 | 200    |
      | int64-overflow   | 9223372036854775808 | 1           | 400    |
      | int32-overflow   | 15                  | 2147483648  | 400    |

  # ---------------------------------------------------------------------------
  # POST /user/createWithList  (operationId: createUsersWithListInput)
  # Body: User[] | Responses: 200 User
  # ---------------------------------------------------------------------------

  @createUsersWithListInput @smoke @happy-path
  Scenario: Create multiple users with a list
    When I send a "POST" request to "/user/createWithList" with JSON body:
      """json
      [
        { "id": 101, "username": "listUser1", "firstName": "Ann", "lastName": "Lee",   "email": "ann@email.com", "password": "pw1", "phone": "111", "userStatus": 1 },
        { "id": 102, "username": "listUser2", "firstName": "Bob", "lastName": "Ray",   "email": "bob@email.com", "password": "pw2", "phone": "222", "userStatus": 2 },
        { "id": 103, "username": "listUser3", "firstName": "Cy",  "lastName": "Moss",  "email": "cy@email.com",  "password": "pw3", "phone": "333", "userStatus": 0 }
      ]
      """
    Then the response status code should be 200
    And the response body should match the "User" schema
    And the following users should exist:
      | id  | username  | firstName | lastName | email         | userStatus |
      | 101 | listUser1 | Ann       | Lee      | ann@email.com | 1          |
      | 102 | listUser2 | Bob       | Ray      | bob@email.com | 2          |
      | 103 | listUser3 | Cy        | Moss     | cy@email.com  | 0          |

  @createUsersWithListInput @happy-path @boundary
  Scenario: Create users with a single-element list
    When I send a "POST" request to "/user/createWithList" with JSON body:
      """json
      [
        { "id": 104, "username": "listUser4", "email": "dee@email.com" }
      ]
      """
    Then the response status code should be 200
    And the following users should exist:
      | id  | username  | email         |
      | 104 | listUser4 | dee@email.com |

  @createUsersWithListInput @boundary
  Scenario: Create users with an empty list
    Given I note the total number of users
    When I send a "POST" request to "/user/createWithList" with JSON body:
      """json
      []
      """
    Then the response status code should not be a 5xx server error
    And the total number of users should be unchanged

  @createUsersWithListInput @negative
  Scenario Outline: Create users with an invalid list body (<case>)
    When I send a "POST" request to "/user/createWithList" with JSON body:
      """json
      <body>
      """
    Then the response status code should not be 200

    Examples:
      | case                         | body                                     |
      | body is an object, not array | {"id": 105, "username": "notAList"}      |
      | malformed JSON               | [ {"id": 106, "username": "broken"}      |
      | element is not an object     | ["listUser7"]                            |

  # ---------------------------------------------------------------------------
  # POST /user/createWithArray  -- NOT DEFINED IN openapi.yaml (see header comment)
  # Mirrors createWithList using the `components.requestBodies.UserArray` shape.
  # ---------------------------------------------------------------------------

  @createUsersWithArrayInput @spec-gap @wip @happy-path
  Scenario: Create multiple users with an array
    When I send a "POST" request to "/user/createWithArray" with JSON body:
      """json
      [
        { "id": 201, "username": "arrUser1", "firstName": "Eve", "lastName": "Hart", "email": "eve@email.com", "password": "pw1", "phone": "444", "userStatus": 1 },
        { "id": 202, "username": "arrUser2", "firstName": "Gus", "lastName": "Pine", "email": "gus@email.com", "password": "pw2", "phone": "555", "userStatus": 1 }
      ]
      """
    Then the response status code should be 200
    And the following users should exist:
      | id  | username | firstName | lastName | email         | userStatus |
      | 201 | arrUser1 | Eve       | Hart     | eve@email.com | 1          |
      | 202 | arrUser2 | Gus       | Pine     | gus@email.com | 1          |

  @createUsersWithArrayInput @spec-gap @wip @boundary
  Scenario: Create users with an empty array
    Given I note the total number of users
    When I send a "POST" request to "/user/createWithArray" with JSON body:
      """json
      []
      """
    Then the response status code should not be a 5xx server error
    And the total number of users should be unchanged

  @createUsersWithArrayInput @spec-gap @wip @negative
  Scenario: Create users with an array endpoint using a non-array body
    When I send a "POST" request to "/user/createWithArray" with JSON body:
      """json
      { "id": 203, "username": "notAnArray" }
      """
    Then the response status code should not be 200

  # ---------------------------------------------------------------------------
  # GET /user/login  (operationId: loginUser)
  # Query: username, password (both optional)
  # Responses: 200 string + headers X-Rate-Limit (int32), X-Expires-After (date-time)
  #            400 Invalid username/password supplied
  # ---------------------------------------------------------------------------

  @loginUser @smoke @happy-path @headers
  Scenario: Log in with valid credentials
    Given I am not logged in
    When I send a "GET" request to "/user/login" with query parameters:
      | name     | value |
      | username | user1 |
      | password | 12345 |
    Then the response status code should be 200
    And the response body should be a non-empty string
    And the response header "X-Rate-Limit" should be present
    And the response header "X-Rate-Limit" should be an int32 integer
    And the response header "X-Expires-After" should be present
    And the response header "X-Expires-After" should be a valid ISO-8601 UTC date-time

  @loginUser @happy-path @headers
  Scenario: Log in with valid credentials requesting XML
    Given I am not logged in
    And the request header "Accept" is "application/xml"
    When I send a "GET" request to "/user/login" with query parameters:
      | name     | value |
      | username | user1 |
      | password | 12345 |
    Then the response status code should be 200
    And the response header "Content-Type" should contain "application/xml"
    And the response header "X-Rate-Limit" should be an int32 integer
    And the response header "X-Expires-After" should be a valid ISO-8601 UTC date-time

  @loginUser @auth @negative
  Scenario Outline: Log in with invalid credentials (<case>)
    Given I am not logged in
    When I send a "GET" request to "/user/login" with query parameters:
      | name     | value      |
      | username | <username> |
      | password | <password> |
    Then the response status code should be 400
    And the response header "X-Expires-After" should not be present

    Examples:
      | case               | username     | password |
      | wrong password     | user1        | wrong    |
      | unknown user       | no-such-user | 12345    |
      | empty username     |              | 12345    |
      | empty password     | user1        |          |
      | both empty         |              |          |

  @loginUser @auth @negative @boundary
  Scenario Outline: Log in omitting optional credential parameters (<case>)
    Given I am not logged in
    When I send a "GET" request to "/user/login<query>"
    Then the response status code should be 400

    Examples:
      | case              | query            |
      | no parameters     |                  |
      | username only     | ?username=user1  |
      | password only     | ?password=12345  |

  # ---------------------------------------------------------------------------
  # GET /user/logout  (operationId: logoutUser)
  # Responses: 200
  # ---------------------------------------------------------------------------

  @logoutUser @smoke @happy-path
  Scenario: Log out the current user session
    When I send a "GET" request to "/user/logout"
    Then the response status code should be 200

  @logoutUser @boundary
  Scenario: Log out when no user session exists
    Given I am not logged in
    When I send a "GET" request to "/user/logout"
    Then the response status code should be 200

  @logoutUser @boundary
  Scenario: Log out twice in a row
    When I send a "GET" request to "/user/logout"
    And I send a "GET" request to "/user/logout"
    Then the response status code should be 200

  # ---------------------------------------------------------------------------
  # GET /user/{username}  (operationId: getUserByName)
  # Responses: 200 User | 400 Invalid username supplied | 404 User not found
  # ---------------------------------------------------------------------------

  @getUserByName @smoke @happy-path
  Scenario: Get an existing user by username
    When I send a "GET" request to "/user/user1"
    Then the response status code should be 200
    And the response body should match the "User" schema
    And the response JSON field "username" should be "user1"
    And the response JSON field "firstName" should be "John"
    And the response JSON field "lastName" should be "James"
    And the response JSON field "email" should be "john@email.com"
    And the response JSON field "userStatus" should be 1

  @getUserByName @happy-path
  Scenario: Get an existing user by username as XML
    Given the request header "Accept" is "application/xml"
    When I send a "GET" request to "/user/user1"
    Then the response status code should be 200
    And the response header "Content-Type" should contain "application/xml"
    And the response XML element "/user/username" should be "user1"

  @getUserByName @negative
  Scenario: Get a user that does not exist
    Given no user exists with username "no-such-user"
    When I send a "GET" request to "/user/no-such-user"
    Then the response status code should be 404

  @getUserByName @negative @boundary
  Scenario Outline: Get a user with an invalid username (<case>)
    When I send a "GET" request to "/user/<username>"
    Then the response status code should be one of "400, 404"

    Examples:
      | case                    | username   |
      | whitespace only         | %20        |
      | URL-encoded slash       | user%2F1   |
      | special characters      | %3Cscript%3E |

  # ---------------------------------------------------------------------------
  # PUT /user/{username}  (operationId: updateUser)
  # Responses: 200 | 400 bad request | 404 user not found
  # ---------------------------------------------------------------------------

  @updateUser @smoke @happy-path
  Scenario: Update an existing user
    When I send a "PUT" request to "/user/user1" with JSON body:
      """json
      {
        "id": 1,
        "username": "user1",
        "firstName": "Johnny",
        "lastName": "James",
        "email": "johnny@email.com",
        "password": "54321",
        "phone": "67890",
        "userStatus": 2
      }
      """
    Then the response status code should be 200
    When I send a "GET" request to "/user/user1"
    Then the response status code should be 200
    And the response JSON field "firstName" should be "Johnny"
    And the response JSON field "email" should be "johnny@email.com"
    And the response JSON field "userStatus" should be 2

  @updateUser @negative
  Scenario: Update a user that does not exist
    Given no user exists with username "no-such-user"
    When I send a "PUT" request to "/user/no-such-user" with JSON body:
      """json
      {
        "id": 999,
        "username": "no-such-user",
        "firstName": "Ghost"
      }
      """
    Then the response status code should be 404

  @updateUser @negative
  Scenario Outline: Update a user with a bad request body (<case>)
    When I send a "PUT" request to "/user/user1" with JSON body:
      """json
      <body>
      """
    Then the response status code should be 400

    Examples:
      | case                         | body                                             |
      | malformed JSON               | {"username": "user1",                            |
      | empty body                   |                                                  |
      | "id" is not an integer       | {"id": "abc", "username": "user1"}               |
      | "userStatus" is not an int32 | {"id": 1, "username": "user1", "userStatus": "x"} |
      | "userStatus" int32 overflow  | {"id": 1, "username": "user1", "userStatus": 2147483648} |
      | "id" int64 overflow          | {"id": 9223372036854775808, "username": "user1"} |

  # ---------------------------------------------------------------------------
  # DELETE /user/{username}  (operationId: deleteUser)
  # Responses: 200 User deleted | 400 Invalid username supplied | 404 User not found
  # ---------------------------------------------------------------------------

  @deleteUser @smoke @happy-path
  Scenario: Delete an existing user
    Given a user exists with:
      """json
      {
        "id": 50,
        "username": "toDelete",
        "firstName": "Temp",
        "lastName": "User",
        "email": "temp@email.com",
        "password": "pw",
        "phone": "000",
        "userStatus": 0
      }
      """
    When I send a "DELETE" request to "/user/toDelete"
    Then the response status code should be 200
    When I send a "GET" request to "/user/toDelete"
    Then the response status code should be 404

  @deleteUser @negative
  Scenario: Delete a user that does not exist
    Given no user exists with username "no-such-user"
    When I send a "DELETE" request to "/user/no-such-user"
    Then the response status code should be 404

  @deleteUser @negative @boundary
  Scenario: Delete the same user twice
    Given a user exists with username "deleteTwice"
    When I send a "DELETE" request to "/user/deleteTwice"
    Then the response status code should be 200
    When I send a "DELETE" request to "/user/deleteTwice"
    Then the response status code should be 404

  @deleteUser @negative @boundary
  Scenario Outline: Delete a user with an invalid username (<case>)
    When I send a "DELETE" request to "/user/<username>"
    Then the response status code should be one of "400, 404"

    Examples:
      | case               | username     |
      | whitespace only    | %20          |
      | URL-encoded slash  | user%2F1     |
      | special characters | %3Cscript%3E |
