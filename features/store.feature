# Source of truth: src/main/resources/openapi.yaml (Swagger Petstore - OpenAPI 3.0, v1.0.27)
#
# Security (per spec):
#   - GET /store/inventory requires the `api_key` header.
#   - POST /store/order, GET/DELETE /store/order/{orderId} declare no security requirement.
# The spec does not enumerate a 401 response for `api_key` failures (it falls under
# `default: Unexpected error`); 401 is used below as the conventional expectation.
#
# Spec-documented orderId ranges:
#   - GET    /store/order/{orderId}: "For valid response try integer IDs with value <= 5 or > 10.
#                                     Other values will generate exceptions."
#   - DELETE /store/order/{orderId}: "For valid response try integer IDs with value < 1000.
#                                     Anything above 1000 or non-integers will generate API errors."

@store
Feature: Store resource
  As a Petstore API client
  I want to view inventory and manage purchase orders
  So that I can buy pets and track their delivery

  Background:
    Given the Petstore API is reachable at the configured base URL
    And the request header "api_key" is set to a valid API key
    And the request header "Accept" is "application/json"

  # ---------------------------------------------------------------------------
  # GET /store/inventory  (operationId: getInventory)
  # Responses: 200 map<string, int32>
  # ---------------------------------------------------------------------------

  @getInventory @smoke @happy-path
  Scenario: Get pet inventories by status
    Given the following pets exist:
      """json
      [
        { "id": 4001, "name": "InvA", "photoUrls": [], "status": "available" },
        { "id": 4002, "name": "InvP", "photoUrls": [], "status": "pending" },
        { "id": 4003, "name": "InvS", "photoUrls": [], "status": "sold" }
      ]
      """
    When I send a "GET" request to "/store/inventory"
    Then the response status code should be 200
    And the response body should be a JSON object
    And every value in the response object should be an int32 integer
    And the response object should contain the keys:
      | key       |
      | available |
      | pending   |
      | sold      |

  @getInventory @enum
  Scenario Outline: Inventory count for status "<status>" reflects a newly added pet
    Given I note the inventory count for status "<status>"
    And a pet exists with status "<status>"
    When I send a "GET" request to "/store/inventory"
    Then the response status code should be 200
    And the inventory count for status "<status>" should have increased by 1

    Examples:
      | status    |
      | available |
      | pending   |
      | sold      |

  @getInventory @auth @negative
  Scenario Outline: Get inventory with <api_key>
    Given the request header "api_key" is <api_key>
    When I send a "GET" request to "/store/inventory"
    Then the response status code should be 401

    Examples:
      | api_key                   |
      | not set                   |
      | set to an invalid API key |
      | set to an empty value     |

  # ---------------------------------------------------------------------------
  # POST /store/order  (operationId: placeOrder)
  # Responses: 200 Order | 400 Invalid input | 422 Validation exception
  # ---------------------------------------------------------------------------

  @placeOrder @smoke @happy-path
  Scenario: Place an order for a pet
    Given a pet exists with id 198772 and status "available"
    When I send a "POST" request to "/store/order" with JSON body:
      """json
      {
        "id": 10,
        "petId": 198772,
        "quantity": 7,
        "shipDate": "2026-12-31T10:00:00.000Z",
        "status": "approved",
        "complete": true
      }
      """
    Then the response status code should be 200
    And the response body should match the "Order" schema
    And the response JSON field "id" should be 10
    And the response JSON field "petId" should be 198772
    And the response JSON field "quantity" should be 7
    And the response JSON field "status" should be "approved"
    And the response JSON field "complete" should be true
    And the response JSON field "shipDate" should be a valid ISO-8601 date-time

  @placeOrder @happy-path
  Scenario: Place an order using form-urlencoded data
    Given the request header "Content-Type" is "application/x-www-form-urlencoded"
    When I send a "POST" request to "/store/order" with form parameters:
      | name     | value  |
      | id       | 11     |
      | petId    | 198772 |
      | quantity | 1      |
      | status   | placed |
      | complete | false  |
    Then the response status code should be 200
    And the response JSON field "id" should be 11
    And the response JSON field "status" should be "placed"

  @placeOrder @enum
  Scenario Outline: Place an order with status "<status>"
    When I send a "POST" request to "/store/order" with JSON body:
      """json
      {
        "id": 12,
        "petId": 198772,
        "quantity": 1,
        "status": "<status>",
        "complete": false
      }
      """
    Then the response status code should be 200
    And the response JSON field "status" should be "<status>"

    Examples:
      | status    |
      | placed    |
      | approved  |
      | delivered |

  @placeOrder @negative @enum @boundary
  Scenario Outline: Place an order with an invalid Order.status value "<status>"
    When I send a "POST" request to "/store/order" with JSON body:
      """json
      {
        "id": 13,
        "petId": 198772,
        "quantity": 1,
        "status": "<status>"
      }
      """
    Then the response status code should be 422

    Examples:
      | status    |
      | shipped   |
      | cancelled |
      | PLACED    |
      |           |

  @placeOrder @negative
  Scenario Outline: Place an order with an invalid request body (<case>)
    When I send a "POST" request to "/store/order" with JSON body:
      """json
      <body>
      """
    Then the response status code should be <status>

    Examples:
      | case                       | body                                                  | status |
      | malformed JSON             | {"id": 14, "petId":                                   | 400    |
      | empty body                 |                                                       | 400    |
      | "petId" is not an integer  | {"id": 14, "petId": "abc", "quantity": 1}             | 422    |
      | "quantity" not an integer  | {"id": 14, "petId": 198772, "quantity": "many"}       | 422    |
      | "shipDate" not a date-time | {"id": 14, "petId": 198772, "shipDate": "tomorrow"}   | 422    |
      | "complete" not a boolean   | {"id": 14, "petId": 198772, "complete": "yes"}        | 422    |

  @placeOrder @boundary
  Scenario Outline: Place an order with boundary numeric values (<case>)
    When I send a "POST" request to "/store/order" with JSON body:
      """json
      {
        "id": <id>,
        "petId": <petId>,
        "quantity": <quantity>,
        "status": "placed"
      }
      """
    Then the response status code should be <status>

    Examples:
      | case                           | id                   | petId                | quantity    | status |
      | int64 max order id             | 9223372036854775807  | 198772               | 1           | 200    |
      | int64 max pet id               | 15                   | 9223372036854775807  | 1           | 200    |
      | int32 max quantity             | 16                   | 198772               | 2147483647  | 200    |
      | order id int64 overflow        | 9223372036854775808  | 198772               | 1           | 400    |
      | pet id int64 overflow          | 17                   | 9223372036854775808  | 1           | 400    |
      | quantity int32 overflow        | 18                   | 198772               | 2147483648  | 400    |
      | order id int64 underflow       | -9223372036854775809 | 198772               | 1           | 400    |

  # ---------------------------------------------------------------------------
  # GET /store/order/{orderId}  (operationId: getOrderById)
  # Responses: 200 Order | 400 Invalid ID supplied | 404 Order not found
  # ---------------------------------------------------------------------------

  @getOrderById @smoke @happy-path
  Scenario: Get an existing order by id
    Given an order exists with:
      """json
      {
        "id": 5,
        "petId": 198772,
        "quantity": 2,
        "shipDate": "2026-12-31T10:00:00.000Z",
        "status": "placed",
        "complete": false
      }
      """
    When I send a "GET" request to "/store/order/5"
    Then the response status code should be 200
    And the response body should match the "Order" schema
    And the response JSON field "id" should be 5
    And the response JSON field "petId" should be 198772
    And the response JSON field "status" should be "placed"

  @getOrderById @enum
  Scenario Outline: Get an order whose status is "<status>"
    Given an order exists with id 3 and status "<status>"
    When I send a "GET" request to "/store/order/3"
    Then the response status code should be 200
    And the response JSON field "status" should be "<status>"

    Examples:
      | status    |
      | placed    |
      | approved  |
      | delivered |

  @getOrderById @negative
  Scenario: Get an order that does not exist
    Given no order exists with id 999
    When I send a "GET" request to "/store/order/999"
    Then the response status code should be 404

  @getOrderById @boundary
  Scenario Outline: Get an order within the spec-documented valid id range (<orderId>)
    Given an order exists with id <orderId> and status "placed"
    When I send a "GET" request to "/store/order/<orderId>"
    Then the response status code should be 200
    And the response JSON field "id" should be <orderId>

    Examples:
      | orderId             |
      | 1                   |
      | 5                   |
      | 11                  |
      | 9223372036854775807 |

  @getOrderById @negative @boundary
  Scenario Outline: Get an order with an id the spec documents as generating exceptions (<orderId>)
    When I send a "GET" request to "/store/order/<orderId>"
    Then the response status code should be one of "400, 404"

    Examples:
      | orderId |
      | 6       |
      | 10      |

  @getOrderById @negative @boundary
  Scenario Outline: Get an order with an invalid id (<case>)
    When I send a "GET" request to "/store/order/<orderId>"
    Then the response status code should be 400

    Examples:
      | case                      | orderId              |
      | non-numeric id            | abc                  |
      | decimal id                | 5.5                  |
      | int64 overflow (max + 1)  | 9223372036854775808  |
      | int64 underflow (min - 1) | -9223372036854775809 |

  # ---------------------------------------------------------------------------
  # DELETE /store/order/{orderId}  (operationId: deleteOrder)
  # Responses: 200 order deleted | 400 Invalid ID supplied | 404 Order not found
  # ---------------------------------------------------------------------------

  @deleteOrder @smoke @happy-path
  Scenario: Delete an existing order
    Given an order exists with id 7 and status "placed"
    When I send a "DELETE" request to "/store/order/7"
    Then the response status code should be 200
    When I send a "GET" request to "/store/order/7"
    Then the response status code should be 404

  @deleteOrder @negative
  Scenario: Delete an order that does not exist
    Given no order exists with id 998
    When I send a "DELETE" request to "/store/order/998"
    Then the response status code should be 404

  @deleteOrder @boundary
  Scenario Outline: Delete an order within the spec-documented valid id range (<orderId>)
    Given an order exists with id <orderId> and status "placed"
    When I send a "DELETE" request to "/store/order/<orderId>"
    Then the response status code should be 200

    Examples:
      | orderId |
      | 1       |
      | 999     |

  @deleteOrder @negative @boundary
  Scenario Outline: Delete an order with an id outside the spec-documented valid range (<orderId>)
    When I send a "DELETE" request to "/store/order/<orderId>"
    Then the response status code should be one of "400, 404"

    Examples:
      | orderId             |
      | 1000                |
      | 1001                |
      | 9223372036854775807 |

  @deleteOrder @negative @boundary
  Scenario Outline: Delete an order with an invalid id (<case>)
    When I send a "DELETE" request to "/store/order/<orderId>"
    Then the response status code should be 400

    Examples:
      | case                      | orderId              |
      | non-numeric id            | abc                  |
      | decimal id                | 7.5                  |
      | int64 overflow (max + 1)  | 9223372036854775808  |
      | int64 underflow (min - 1) | -9223372036854775809 |
