# Source of truth: src/main/resources/openapi.yaml (Swagger Petstore - OpenAPI 3.0, v1.0.27)
#
# Security (per spec):
#   - All /pet operations require `petstore_auth` (OAuth2 implicit) with scopes `write:pets` AND `read:pets`.
#   - GET /pet/{petId} additionally accepts `api_key` (header) as an alternative security requirement.
# The spec does not enumerate 401/403 responses (they fall under `default: Unexpected error`);
# auth-failure expectations below follow OAuth2 bearer-token conventions (RFC 6750):
#   missing/invalid credentials -> 401, insufficient scope -> 403.

@pet
Feature: Pet resource
  As a Petstore API client
  I want to create, read, update, delete and upload images for pets
  So that the store's pet catalogue stays accurate

  Background:
    Given the Petstore API is reachable at the configured base URL
    And I am authenticated via "petstore_auth" with scopes "write:pets, read:pets"
    And the request header "Accept" is "application/json"

  # ---------------------------------------------------------------------------
  # PUT /pet  (operationId: updatePet)
  # Responses: 200 Pet | 400 Invalid ID supplied | 404 Pet not found | 422 Validation exception
  # ---------------------------------------------------------------------------

  @updatePet @smoke @happy-path
  Scenario: Update an existing pet
    Given a pet exists with:
      """json
      {
        "id": 10,
        "name": "doggie",
        "category": { "id": 1, "name": "Dogs" },
        "photoUrls": ["https://example.com/doggie.png"],
        "tags": [ { "id": 1, "name": "tag1" } ],
        "status": "available"
      }
      """
    When I send a "PUT" request to "/pet" with JSON body:
      """json
      {
        "id": 10,
        "name": "doggie-renamed",
        "category": { "id": 2, "name": "Cats" },
        "photoUrls": ["https://example.com/doggie-v2.png"],
        "tags": [ { "id": 1, "name": "tag1" }, { "id": 2, "name": "tag2" } ],
        "status": "pending"
      }
      """
    Then the response status code should be 200
    And the response body should match the "Pet" schema
    And the response JSON field "id" should be 10
    And the response JSON field "name" should be "doggie-renamed"
    And the response JSON field "category.name" should be "Cats"
    And the response JSON field "tags" should be an array of length 2
    And the response JSON field "status" should be "pending"

  @updatePet @enum
  Scenario Outline: Update an existing pet's status to "<status>"
    Given a pet exists with id 10 and status "available"
    When I send a "PUT" request to "/pet" with JSON body:
      """json
      {
        "id": 10,
        "name": "doggie",
        "photoUrls": ["https://example.com/doggie.png"],
        "status": "<status>"
      }
      """
    Then the response status code should be 200
    And the response JSON field "status" should be "<status>"

    Examples:
      | status    |
      | available |
      | pending   |
      | sold      |

  @updatePet @negative
  Scenario: Update a pet that does not exist
    Given no pet exists with id 999999
    When I send a "PUT" request to "/pet" with JSON body:
      """json
      {
        "id": 999999,
        "name": "ghost",
        "photoUrls": ["https://example.com/ghost.png"],
        "status": "available"
      }
      """
    Then the response status code should be 404

  @updatePet @negative
  Scenario Outline: Update a pet with an invalid request body (<case>)
    Given a pet exists with id 10 and status "available"
    When I send a "PUT" request to "/pet" with JSON body:
      """json
      <body>
      """
    Then the response status code should be <status>

    Examples:
      | case                          | body                                                                        | status |
      | non-integer id                | {"id": "abc", "name": "doggie", "photoUrls": []}                            | 400    |
      | missing required "name"       | {"id": 10, "photoUrls": ["https://example.com/a.png"]}                      | 422    |
      | missing required "photoUrls"  | {"id": 10, "name": "doggie"}                                                | 422    |
      | "photoUrls" is not an array   | {"id": 10, "name": "doggie", "photoUrls": "https://example.com/a.png"}      | 422    |
      | "category" is not an object   | {"id": 10, "name": "doggie", "photoUrls": [], "category": "Dogs"}           | 422    |
      | "tags" is not an array        | {"id": 10, "name": "doggie", "photoUrls": [], "tags": {"id": 1}}            | 422    |
      | invalid Pet.status enum value | {"id": 10, "name": "doggie", "photoUrls": [], "status": "adopted"}          | 422    |

  @updatePet @boundary
  Scenario Outline: Update a pet using a boundary int64 id (<case>)
    When I send a "PUT" request to "/pet" with JSON body:
      """json
      {
        "id": <id>,
        "name": "boundary-pet",
        "photoUrls": ["https://example.com/b.png"],
        "status": "available"
      }
      """
    Then the response status code should be <status>

    Examples:
      | case                         | id                   | status |
      | int64 overflow (max + 1)     | 9223372036854775808  | 400    |
      | int64 underflow (min - 1)    | -9223372036854775809 | 400    |
      | decimal id                   | 10.5                 | 400    |

  @updatePet @auth @negative
  Scenario Outline: Update a pet with <credentials>
    Given I am authenticated via "petstore_auth" with <credentials>
    When I send a "PUT" request to "/pet" with JSON body:
      """json
      {
        "id": 10,
        "name": "doggie",
        "photoUrls": ["https://example.com/doggie.png"],
        "status": "available"
      }
      """
    Then the response status code should be <status>

    Examples:
      | credentials                       | status |
      | no access token                   | 401    |
      | an invalid access token           | 401    |
      | an expired access token           | 401    |
      | scopes "read:pets" only           | 403    |
      | scopes "write:pets" only          | 403    |

  # ---------------------------------------------------------------------------
  # POST /pet  (operationId: addPet)
  # Responses: 200 Pet | 400 Invalid input | 422 Validation exception
  # ---------------------------------------------------------------------------

  @addPet @smoke @happy-path
  Scenario: Add a new pet with nested category and tags
    When I send a "POST" request to "/pet" with JSON body:
      """json
      {
        "id": 1001,
        "name": "Rex",
        "category": { "id": 1, "name": "Dogs" },
        "photoUrls": ["https://example.com/rex-1.png", "https://example.com/rex-2.png"],
        "tags": [ { "id": 10, "name": "friendly" }, { "id": 11, "name": "trained" } ],
        "status": "available"
      }
      """
    Then the response status code should be 200
    And the response body should match the "Pet" schema
    And the response JSON field "id" should be 1001
    And the response JSON field "name" should be "Rex"
    And the response JSON field "category.id" should be 1
    And the response JSON field "category.name" should be "Dogs"
    And the response JSON field "photoUrls" should be an array of length 2
    And the response JSON field "tags" should contain:
      | id | name     |
      | 10 | friendly |
      | 11 | trained  |
    And the response JSON field "status" should be "available"

  @addPet @happy-path
  Scenario: Add a new pet with only the required fields
    When I send a "POST" request to "/pet" with JSON body:
      """json
      {
        "name": "Minimal",
        "photoUrls": []
      }
      """
    Then the response status code should be 200
    And the response JSON field "name" should be "Minimal"
    And the response JSON field "photoUrls" should be an empty array

  @addPet @happy-path
  Scenario: Add a new pet using an XML request body
    Given the request header "Content-Type" is "application/xml"
    And the request header "Accept" is "application/xml"
    When I send a "POST" request to "/pet" with body:
      """xml
      <pet>
        <id>1002</id>
        <name>XmlRex</name>
        <category><id>1</id><name>Dogs</name></category>
        <photoUrls><photoUrl>https://example.com/xml-rex.png</photoUrl></photoUrls>
        <tags><tag><id>10</id><name>friendly</name></tag></tags>
        <status>available</status>
      </pet>
      """
    Then the response status code should be 200
    And the response header "Content-Type" should contain "application/xml"
    And the response XML element "/pet/name" should be "XmlRex"

  @addPet @enum
  Scenario Outline: Add a new pet with status "<status>"
    When I send a "POST" request to "/pet" with JSON body:
      """json
      {
        "name": "enum-pet",
        "photoUrls": ["https://example.com/enum.png"],
        "status": "<status>"
      }
      """
    Then the response status code should be 200
    And the response JSON field "status" should be "<status>"

    Examples:
      | status    |
      | available |
      | pending   |
      | sold      |

  @addPet @negative @enum @boundary
  Scenario Outline: Add a new pet with an invalid Pet.status value "<status>"
    When I send a "POST" request to "/pet" with JSON body:
      """json
      {
        "name": "bad-status",
        "photoUrls": ["https://example.com/bad.png"],
        "status": "<status>"
      }
      """
    Then the response status code should be 422

    Examples:
      | status    |
      | adopted   |
      | AVAILABLE |
      | Sold      |
      |           |

  @addPet @negative
  Scenario Outline: Add a new pet with an invalid request body (<case>)
    When I send a "POST" request to "/pet" with JSON body:
      """json
      <body>
      """
    Then the response status code should be <status>

    Examples:
      | case                         | body                                                         | status |
      | malformed JSON               | {"name": "Rex", "photoUrls": [                               | 400    |
      | empty body                   |                                                              | 400    |
      | missing required "name"      | {"photoUrls": ["https://example.com/a.png"]}                 | 422    |
      | missing required "photoUrls" | {"name": "Rex"}                                              | 422    |
      | "name" is not a string       | {"name": 123, "photoUrls": []}                               | 422    |
      | tag "id" is not an integer   | {"name": "Rex", "photoUrls": [], "tags": [{"id": "x"}]}      | 422    |
      | category "id" not an integer | {"name": "Rex", "photoUrls": [], "category": {"id": "x"}}    | 422    |

  @addPet @boundary
  Scenario Outline: Add a new pet with a boundary int64 id (<case>)
    When I send a "POST" request to "/pet" with JSON body:
      """json
      {
        "id": <id>,
        "name": "boundary-pet",
        "photoUrls": ["https://example.com/b.png"]
      }
      """
    Then the response status code should be <status>

    Examples:
      | case                      | id                   | status |
      | zero                      | 0                    | 200    |
      | one                       | 1                    | 200    |
      | int64 max                 | 9223372036854775807  | 200    |
      | int64 overflow (max + 1)  | 9223372036854775808  | 400    |
      | int64 underflow (min - 1) | -9223372036854775809 | 400    |

  @addPet @auth @negative
  Scenario Outline: Add a new pet with <credentials>
    Given I am authenticated via "petstore_auth" with <credentials>
    When I send a "POST" request to "/pet" with JSON body:
      """json
      {
        "name": "Rex",
        "photoUrls": ["https://example.com/rex.png"]
      }
      """
    Then the response status code should be <status>

    Examples:
      | credentials              | status |
      | no access token          | 401    |
      | an invalid access token  | 401    |
      | an expired access token  | 401    |
      | scopes "read:pets" only  | 403    |
      | scopes "write:pets" only | 403    |

  # ---------------------------------------------------------------------------
  # GET /pet/findByStatus  (operationId: findPetsByStatus)
  # Query: status (required, enum available|pending|sold, default available, explode)
  # Responses: 200 Pet[] | 400 Invalid status value
  # ---------------------------------------------------------------------------

  @findPetsByStatus @smoke @happy-path @enum
  Scenario Outline: Find pets by status "<status>"
    Given the following pets exist:
      """json
      [
        { "id": 2001, "name": "Avail",   "category": { "id": 1, "name": "Dogs" }, "photoUrls": [], "tags": [ { "id": 1, "name": "tag1" } ], "status": "available" },
        { "id": 2002, "name": "Pend",    "category": { "id": 2, "name": "Cats" }, "photoUrls": [], "tags": [ { "id": 2, "name": "tag2" } ], "status": "pending" },
        { "id": 2003, "name": "Sold",    "category": { "id": 1, "name": "Dogs" }, "photoUrls": [], "tags": [ { "id": 3, "name": "tag3" } ], "status": "sold" }
      ]
      """
    When I send a "GET" request to "/pet/findByStatus" with query parameters:
      | name   | value    |
      | status | <status> |
    Then the response status code should be 200
    And the response body should be a JSON array of "Pet"
    And the response array should contain pets:
      | id   | name   | status   |
      | <id> | <name> | <status> |
    And every item in the response array should have field "status" equal to "<status>"

    Examples:
      | status    | id   | name  |
      | available | 2001 | Avail |
      | pending   | 2002 | Pend  |
      | sold      | 2003 | Sold  |

  @findPetsByStatus @happy-path
  Scenario: Find pets by multiple comma-separated status values
    Given the following pets exist:
      """json
      [
        { "id": 2001, "name": "Avail", "photoUrls": [], "status": "available" },
        { "id": 2002, "name": "Pend",  "photoUrls": [], "status": "pending" },
        { "id": 2003, "name": "Sold",  "photoUrls": [], "status": "sold" }
      ]
      """
    When I send a "GET" request to "/pet/findByStatus" with query parameters:
      | name   | value             |
      | status | available,pending |
    Then the response status code should be 200
    And the response array should contain pets:
      | id   | name  | status    |
      | 2001 | Avail | available |
      | 2002 | Pend  | pending   |
    And the response array should not contain a pet with id 2003

  @findPetsByStatus @boundary
  Scenario: Find pets by status when no pets match returns an empty array
    Given no pets exist with status "sold"
    When I send a "GET" request to "/pet/findByStatus" with query parameters:
      | name   | value |
      | status | sold  |
    Then the response status code should be 200
    And the response body should be an empty JSON array

  @findPetsByStatus @negative @enum @boundary
  Scenario Outline: Find pets by an invalid status value "<status>"
    When I send a "GET" request to "/pet/findByStatus" with query parameters:
      | name   | value    |
      | status | <status> |
    Then the response status code should be 400

    Examples:
      | status    |
      | adopted   |
      | AVAILABLE |
      | 123       |
      |           |

  @findPetsByStatus @negative
  Scenario: Find pets by status without the required status parameter
    When I send a "GET" request to "/pet/findByStatus"
    Then the response status code should be 400

  @findPetsByStatus @auth @negative
  Scenario Outline: Find pets by status with <credentials>
    Given I am authenticated via "petstore_auth" with <credentials>
    When I send a "GET" request to "/pet/findByStatus" with query parameters:
      | name   | value     |
      | status | available |
    Then the response status code should be <status>

    Examples:
      | credentials              | status |
      | no access token          | 401    |
      | an invalid access token  | 401    |
      | scopes "write:pets" only | 403    |

  # ---------------------------------------------------------------------------
  # GET /pet/findByTags  (operationId: findPetsByTags)
  # Query: tags (required, string[], explode)
  # Responses: 200 Pet[] | 400 Invalid tag value
  # ---------------------------------------------------------------------------

  @findPetsByTags @smoke @happy-path
  Scenario: Find pets by a single tag
    Given the following pets exist:
      """json
      [
        { "id": 3001, "name": "Tagged1", "photoUrls": [], "tags": [ { "id": 1, "name": "tag1" } ], "status": "available" },
        { "id": 3002, "name": "Tagged2", "photoUrls": [], "tags": [ { "id": 2, "name": "tag2" } ], "status": "pending" }
      ]
      """
    When I send a "GET" request to "/pet/findByTags" with query parameters:
      | name | value |
      | tags | tag1  |
    Then the response status code should be 200
    And the response body should be a JSON array of "Pet"
    And the response array should contain pets:
      | id   | name    | status    | tags.name |
      | 3001 | Tagged1 | available | tag1      |
    And the response array should not contain a pet with id 3002

  @findPetsByTags @happy-path
  Scenario: Find pets by multiple tags (exploded query parameter)
    Given the following pets exist:
      """json
      [
        { "id": 3001, "name": "Tagged1", "photoUrls": [], "tags": [ { "id": 1, "name": "tag1" } ], "status": "available" },
        { "id": 3002, "name": "Tagged2", "photoUrls": [], "tags": [ { "id": 2, "name": "tag2" } ], "status": "pending" },
        { "id": 3003, "name": "Tagged3", "photoUrls": [], "tags": [ { "id": 3, "name": "tag3" } ], "status": "sold" }
      ]
      """
    When I send a "GET" request to "/pet/findByTags" with query parameters:
      | name | value |
      | tags | tag1  |
      | tags | tag2  |
    Then the response status code should be 200
    And the response array should contain pets:
      | id   | name    | status    | tags.name |
      | 3001 | Tagged1 | available | tag1      |
      | 3002 | Tagged2 | pending   | tag2      |
    And the response array should not contain a pet with id 3003

  @findPetsByTags @boundary
  Scenario: Find pets by a tag that no pet has returns an empty array
    When I send a "GET" request to "/pet/findByTags" with query parameters:
      | name | value           |
      | tags | no-such-tag-xyz |
    Then the response status code should be 200
    And the response body should be an empty JSON array

  @findPetsByTags @negative
  Scenario: Find pets by tags without the required tags parameter
    When I send a "GET" request to "/pet/findByTags"
    Then the response status code should be 400

  @findPetsByTags @auth @negative
  Scenario Outline: Find pets by tags with <credentials>
    Given I am authenticated via "petstore_auth" with <credentials>
    When I send a "GET" request to "/pet/findByTags" with query parameters:
      | name | value |
      | tags | tag1  |
    Then the response status code should be <status>

    Examples:
      | credentials              | status |
      | no access token          | 401    |
      | an invalid access token  | 401    |
      | scopes "write:pets" only | 403    |

  # ---------------------------------------------------------------------------
  # GET /pet/{petId}  (operationId: getPetById)
  # Security: api_key OR petstore_auth (write:pets, read:pets)
  # Responses: 200 Pet | 400 Invalid ID supplied | 404 Pet not found
  # ---------------------------------------------------------------------------

  @getPetById @smoke @happy-path
  Scenario: Get an existing pet by id
    Given a pet exists with:
      """json
      {
        "id": 10,
        "name": "doggie",
        "category": { "id": 1, "name": "Dogs" },
        "photoUrls": ["https://example.com/doggie.png"],
        "tags": [ { "id": 1, "name": "tag1" } ],
        "status": "available"
      }
      """
    When I send a "GET" request to "/pet/10"
    Then the response status code should be 200
    And the response body should match the "Pet" schema
    And the response JSON field "id" should be 10
    And the response JSON field "name" should be "doggie"
    And the response JSON field "category.name" should be "Dogs"
    And the response JSON field "tags[0].name" should be "tag1"

  @getPetById @happy-path
  Scenario: Get an existing pet by id as XML
    Given a pet exists with id 10 and status "available"
    And the request header "Accept" is "application/xml"
    When I send a "GET" request to "/pet/10"
    Then the response status code should be 200
    And the response header "Content-Type" should contain "application/xml"
    And the response XML element "/pet/id" should be "10"

  @getPetById @auth @happy-path
  Scenario: Get a pet by id using only the api_key header
    Given a pet exists with id 10 and status "available"
    And I am not authenticated via "petstore_auth"
    And the request header "api_key" is set to a valid API key
    When I send a "GET" request to "/pet/10"
    Then the response status code should be 200
    And the response JSON field "id" should be 10

  @getPetById @negative
  Scenario: Get a pet that does not exist
    Given no pet exists with id 999999
    When I send a "GET" request to "/pet/999999"
    Then the response status code should be 404

  @getPetById @negative @boundary
  Scenario Outline: Get a pet with an invalid or boundary id (<case>)
    When I send a "GET" request to "/pet/<petId>"
    Then the response status code should be <status>

    Examples:
      | case                         | petId                | status |
      | non-numeric id               | abc                  | 400    |
      | decimal id                   | 10.5                 | 400    |
      | int64 overflow (max + 1)     | 9223372036854775808  | 400    |
      | int64 underflow (min - 1)    | -9223372036854775809 | 400    |
      | int64 max, no such pet       | 9223372036854775807  | 404    |
      | int64 min, no such pet       | -9223372036854775808 | 404    |
      | zero, no such pet            | 0                    | 404    |
      | negative, no such pet        | -1                   | 404    |

  @getPetById @auth @negative
  Scenario Outline: Get a pet by id with <credentials>
    Given a pet exists with id 10 and status "available"
    And I am authenticated via "petstore_auth" with <credentials>
    And the request header "api_key" is <api_key>
    When I send a "GET" request to "/pet/10"
    Then the response status code should be <status>

    Examples:
      | credentials              | api_key                   | status |
      | no access token          | not set                   | 401    |
      | an invalid access token  | not set                   | 401    |
      | no access token          | set to an invalid API key | 401    |
      | scopes "write:pets" only | not set                   | 403    |

  # ---------------------------------------------------------------------------
  # POST /pet/{petId}  (operationId: updatePetWithForm)
  # Query: name (string), status (string)
  # Responses: 200 Pet | 400 Invalid input
  # ---------------------------------------------------------------------------

  @updatePetWithForm @smoke @happy-path
  Scenario: Update a pet's name and status with form data
    Given a pet exists with id 10 and status "available"
    When I send a "POST" request to "/pet/10" with query parameters:
      | name   | value      |
      | name   | doggie-new |
      | status | sold       |
    Then the response status code should be 200
    And the response body should match the "Pet" schema
    And the response JSON field "id" should be 10
    And the response JSON field "name" should be "doggie-new"
    And the response JSON field "status" should be "sold"

  @updatePetWithForm @enum
  Scenario Outline: Update a pet's status to "<status>" with form data
    Given a pet exists with id 10 and status "available"
    When I send a "POST" request to "/pet/10" with query parameters:
      | name   | value    |
      | status | <status> |
    Then the response status code should be 200
    And the response JSON field "status" should be "<status>"

    Examples:
      | status    |
      | available |
      | pending   |
      | sold      |

  @updatePetWithForm @negative @enum @boundary
  Scenario Outline: Update a pet with an invalid Pet.status value "<status>" via form data
    Given a pet exists with id 10 and status "available"
    When I send a "POST" request to "/pet/10" with query parameters:
      | name   | value    |
      | status | <status> |
    Then the response status code should be 400

    Examples:
      | status    |
      | adopted   |
      | AVAILABLE |

  @updatePetWithForm @negative @boundary
  Scenario Outline: Update a pet with form data using an invalid id (<case>)
    When I send a "POST" request to "/pet/<petId>" with query parameters:
      | name | value  |
      | name | doggie |
    Then the response status code should be 400

    Examples:
      | case                      | petId                |
      | non-numeric id            | abc                  |
      | decimal id                | 10.5                 |
      | int64 overflow (max + 1)  | 9223372036854775808  |
      | int64 underflow (min - 1) | -9223372036854775809 |

  @updatePetWithForm @auth @negative
  Scenario Outline: Update a pet with form data with <credentials>
    Given a pet exists with id 10 and status "available"
    And I am authenticated via "petstore_auth" with <credentials>
    When I send a "POST" request to "/pet/10" with query parameters:
      | name | value  |
      | name | doggie |
    Then the response status code should be <status>

    Examples:
      | credentials              | status |
      | no access token          | 401    |
      | an invalid access token  | 401    |
      | scopes "read:pets" only  | 403    |

  # ---------------------------------------------------------------------------
  # DELETE /pet/{petId}  (operationId: deletePet)
  # Header: api_key (optional)
  # Responses: 200 Pet deleted | 400 Invalid pet value
  # ---------------------------------------------------------------------------

  @deletePet @smoke @happy-path
  Scenario: Delete an existing pet
    Given a pet exists with id 10 and status "available"
    When I send a "DELETE" request to "/pet/10"
    Then the response status code should be 200
    When I send a "GET" request to "/pet/10"
    Then the response status code should be 404

  @deletePet @happy-path
  Scenario: Delete an existing pet supplying the optional api_key header
    Given a pet exists with id 10 and status "available"
    And the request header "api_key" is set to a valid API key
    When I send a "DELETE" request to "/pet/10"
    Then the response status code should be 200

  @deletePet @negative @boundary
  Scenario Outline: Delete a pet with an invalid pet value (<case>)
    When I send a "DELETE" request to "/pet/<petId>"
    Then the response status code should be 400

    Examples:
      | case                      | petId                |
      | non-numeric id            | abc                  |
      | decimal id                | 10.5                 |
      | int64 overflow (max + 1)  | 9223372036854775808  |
      | int64 underflow (min - 1) | -9223372036854775809 |

  @deletePet @auth @negative
  Scenario Outline: Delete a pet with <credentials>
    Given a pet exists with id 10 and status "available"
    And I am authenticated via "petstore_auth" with <credentials>
    When I send a "DELETE" request to "/pet/10"
    Then the response status code should be <status>
    And a pet with id 10 should still exist

    Examples:
      | credentials              | status |
      | no access token          | 401    |
      | an invalid access token  | 401    |
      | scopes "read:pets" only  | 403    |

  # ---------------------------------------------------------------------------
  # POST /pet/{petId}/uploadImage  (operationId: uploadFile)
  # Query: additionalMetadata (optional) | Body: application/octet-stream
  # Responses: 200 ApiResponse | 400 No file uploaded | 404 Pet not found
  # ---------------------------------------------------------------------------

  @uploadFile @smoke @happy-path
  Scenario: Upload an image for an existing pet
    Given a pet exists with id 10 and status "available"
    And the request header "Content-Type" is "application/octet-stream"
    When I send a "POST" request to "/pet/10/uploadImage" with the binary file "fixtures/dog.png"
    Then the response status code should be 200
    And the response body should match the "ApiResponse" schema
    And the response JSON field "code" should be an integer
    And the response JSON field "type" should be a string
    And the response JSON field "message" should be a string

  @uploadFile @happy-path
  Scenario: Upload an image with additional metadata
    Given a pet exists with id 10 and status "available"
    And the request header "Content-Type" is "application/octet-stream"
    When I send a "POST" request to "/pet/10/uploadImage?additionalMetadata=front-profile" with the binary file "fixtures/dog.png"
    Then the response status code should be 200
    And the response body should match the "ApiResponse" schema

  @uploadFile @negative
  Scenario: Upload an image without a file
    Given a pet exists with id 10 and status "available"
    And the request header "Content-Type" is "application/octet-stream"
    When I send a "POST" request to "/pet/10/uploadImage" with an empty body
    Then the response status code should be 400

  @uploadFile @negative
  Scenario: Upload an image for a pet that does not exist
    Given no pet exists with id 999999
    And the request header "Content-Type" is "application/octet-stream"
    When I send a "POST" request to "/pet/999999/uploadImage" with the binary file "fixtures/dog.png"
    Then the response status code should be 404

  @uploadFile @negative @boundary
  Scenario Outline: Upload an image using an invalid or boundary pet id (<case>)
    Given the request header "Content-Type" is "application/octet-stream"
    When I send a "POST" request to "/pet/<petId>/uploadImage" with the binary file "fixtures/dog.png"
    Then the response status code should be <status>

    Examples:
      | case                      | petId               | status |
      | non-numeric id            | abc                 | 400    |
      | int64 overflow (max + 1)  | 9223372036854775808 | 400    |
      | int64 max, no such pet    | 9223372036854775807 | 404    |

  @uploadFile @auth @negative
  Scenario Outline: Upload an image with <credentials>
    Given a pet exists with id 10 and status "available"
    And I am authenticated via "petstore_auth" with <credentials>
    And the request header "Content-Type" is "application/octet-stream"
    When I send a "POST" request to "/pet/10/uploadImage" with the binary file "fixtures/dog.png"
    Then the response status code should be <status>

    Examples:
      | credentials              | status |
      | no access token          | 401    |
      | an invalid access token  | 401    |
      | scopes "read:pets" only  | 403    |
