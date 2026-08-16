--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

---@class Sanitizer
local Sanitizer = {}
Sanitizer.__index = Sanitizer

---@class ValidationIssue
---@field path string[]
---@field code string
---@field message string
---@field received any

---@class ValidationResult
---@field success boolean
---@field data any
---@field error ZError?

---@class Refinement
---@field predicate fun(value: any): boolean
---@field message string

---@class ZError
---@field issues ValidationIssue[]
---@field message string
local ZError = {}
ZError.__index = ZError

---Creates a new ZError instance
---@param issues ValidationIssue[]? Optional array of validation issues
---@return ZError
function ZError:new(issues)
    local obj = {
        issues = issues or {},
        message = "Validation failed"
    }
    setmetatable(obj, self)
    return obj
end

---Adds a validation issue to the error
---@param path string[] Path to the field that failed validation
---@param code string Error code identifier
---@param message string Human-readable error message
---@param received any The actual value that was received
---@return nil
function ZError:addIssue(path, code, message, received)
    self.issues[#self.issues + 1] = {
        path = path,
        code = code,
        message = message,
        received = received
    }
end

---Converts the error to a human-readable string
---@return string Formatted error message
function ZError:toString()
    local messages = {}
    for i = 1, #self.issues do
        local issue = self.issues[i]
        local pathStr = ""
        if issue.path and type(issue.path) == "table" then
            pathStr = table.concat(issue.path, ".")
        end

        if pathStr == "" then pathStr = "root" end
        messages[#messages + 1] = string.format("[%s]: %s", pathStr, issue.message)
    end

    return table.concat(messages, "; ")
end

---@class Schema
---@field _type string The expected Lua type
---@field _optional boolean Whether the field is optional
---@field _nullable boolean Whether the field can be nil
---@field _default any Default value if field is missing
---@field _hasDefault boolean Whether a default value is set
---@field _refinements Refinement[] Array of custom validation functions
---@field _transform fun(value: any): any? Optional transformation function
---@field _options table Additional options
local Schema = {}
Schema.__index = Schema

---Creates a new Schema instance
---@param type string The expected Lua type ("string", "number", etc.)
---@param options table? Optional configuration options
---@return Schema
function Schema:new(type, options)
    local obj = {
        _type = type,
        _optional = false,
        _nullable = false,
        _default = nil,
        _hasDefault = false,
        _refinements = {},
        _transform = nil,
        _options = options or {}
    }

    setmetatable(obj, self)
    return obj
end

---Creates a deep clone of the schema
---@generic T
---@param self T
---@return T Cloned schema instance
function Schema:_clone()
    local new = {}
    for k, v in pairs(self) do
        if type(v) == "table" and k == "_refinements" then
            new[k] = {}
            for i = 1, #v do
                new[k][i] = v[i]
            end
        else
            new[k] = v
        end
    end

    setmetatable(new, getmetatable(self))
    return new
end

---Makes the schema optional (field can be missing)
---@generic T
---@param self T
---@return T New schema instance with optional flag set
function Schema:Optional()
    ---@diagnostic disable-next-line: undefined-field
    local new = self:_clone()
    new._optional = true
    return new
end

---Makes the schema nullable (field can be nil)
---@generic T
---@param self T
---@return T New schema instance with nullable flag set
function Schema:Nullable()
    ---@diagnostic disable-next-line: undefined-field
    local new = self:_clone()
    new._nullable = true
    return new
end

---Sets a default value for the schema
---@generic T
---@param self T
---@param value any The default value to use when field is missing
---@return T New schema instance with default value set
function Schema:Default(value)
    ---@diagnostic disable-next-line: undefined-field
    local new = self:_clone()
    new._default = value
    new._hasDefault = true
    return new
end

---Adds a custom validation function to the schema
---@generic T
---@param self T
---@param predicate fun(value: any): boolean Function that returns true if value is valid
---@param message string? Optional custom error message
---@return T New schema instance with refinement added
function Schema:Refine(predicate, message)
    ---@diagnostic disable-next-line: undefined-field
    local new = self:_clone()
    new._refinements[#new._refinements + 1] = {
        predicate = predicate,
        message = message or "Custom validation failed"
    }

    return new
end

---Adds a transformation function to the schema
---@generic T
---@param self T
---@param transformer fun(value: any): any Function to transform the validated value
---@return T New schema instance with transformation added
function Schema:Transform(transformer)
    ---@diagnostic disable-next-line: undefined-field
    local new = self:_clone()
    if new._transform then
        -- Chain transformations
        local oldTransform = new._transform
        new._transform = function(value)
            return transformer(oldTransform(value))
        end
    else
        new._transform = transformer
    end

    return new
end

---Parses and validates a value, throwing an error if validation fails
---@param value any The value to validate
---@param path string[]? Optional path for error reporting
---@return any The validated and transformed value
function Schema:Parse(value, path)
    local result = self:SafeParse(value, path)
    if not result.success then
        error(result.error:toString())
    end

    return result.data
end

---Safely parses and validates a value, returning a result object
---@param value any The value to validate
---@param path string[]? Optional path for error reporting
---@return ValidationResult Result object with success flag and data or error
function Schema:SafeParse(value, path)
    path = path or {}
    local error = ZError:new()

    -- Handle undefined/nil values
    if value == nil then
        if self._optional then
            if self._hasDefault then
                return { success = true, data = self._default }
            else
                return { success = true, data = nil }
            end
        elseif self._nullable then
            return { success = true, data = nil }
        elseif self._hasDefault then
            return { success = true, data = self._default }
        else
            error:addIssue(path, "required", "Required", "nil")
            return { success = false, error = error }
        end
    end

    -- Handle null values (if nullable is enabled)
    if value == nil and self._nullable then
        return { success = true, data = nil }
    end

    -- Type validation
    local actualType = type(value)
    if actualType ~= self._type then
        error:addIssue(path, "invalid_type", 
            string.format("Expected %s, received %s", self._type, actualType), 
            actualType)
        return { success = false, error = error }
    end

    -- Type-specific validation
    local typeResult = self:_validateType(value, path, error)
    if not typeResult.success then
        return typeResult
    end

    value = typeResult.data

    -- Custom refinements
    for i = 1, #self._refinements do
        local refinement = self._refinements[i]
        if not refinement.predicate(value) then
            error:addIssue(path, "custom", refinement.message, value)
            return { success = false, error = error }
        end
    end

    -- Transform
    if self._transform then
        value = self._transform(value)
    end

    return { success = true, data = value }
end

---Type-specific validation (override in subclasses)
---@param value any The value to validate
---@param path string[] Path for error reporting
---@param error ZError Error object to add issues to
---@return ValidationResult Validation result
function Schema:_validateType(value, path, error)
    -- Override in subclasses
    return { success = true, data = value }
end

---@class StringSchema : Schema
---@field new fun(self: StringSchema, options: table?): StringSchema
local StringSchema = {}
StringSchema.__index = StringSchema
setmetatable(StringSchema, { __index = Schema })

---Creates a new StringSchema instance
---@param options table? Optional configuration options
---@return StringSchema
function StringSchema:new(options)
    local obj = Schema.new(self, "string", options)
    setmetatable(obj, self)
    ---@cast obj StringSchema
    return obj
end

---Sets minimum length constraint for string
---@param length number Minimum length required
---@param message string? Optional custom error message
---@return StringSchema New schema instance with constraint added
function StringSchema:Min(length, message)
    return self:Refine(
        function(value) return string.len(value) >= length end,
        message or string.format("String must be at least %d characters", length)
    )
end

---Sets maximum length constraint for string
---@param length number Maximum length allowed
---@param message string? Optional custom error message
---@return StringSchema New schema instance with constraint added
function StringSchema:Max(length, message)
    return self:Refine(
        function(value) return string.len(value) <= length end,
        message or string.format("String must be at most %d characters", length)
    )
end

---Sets exact length constraint for string
---@param length number Exact length required
---@param message string? Optional custom error message
---@return StringSchema New schema instance with constraint added
function StringSchema:Length(length, message)
    return self:Refine(
        function(value) return string.len(value) == length end,
        message or string.format("String must be exactly %d characters", length)
    )
end

---Validates email format
---@param message string? Optional custom error message
---@return StringSchema New schema instance with email validation
function StringSchema:Email(message)
    return self:Refine(
        function(value) 
            return string.match(value, "^[%w%._%+%-]+@[%w%._%+%-]+%.%w+$") ~= nil
        end,
        message or "Invalid email format"
    )
end

---Validates URL format
---@param message string? Optional custom error message
---@return StringSchema New schema instance with URL validation
function StringSchema:Url(message)
    return self:Refine(
        function(value)
            return string.match(value, "^https?://[%w%._%+%-]+") ~= nil
        end,
        message or "Invalid URL format"
    )
end

---Validates string against a regex pattern
---@param pattern string Lua pattern to match against
---@param message string? Optional custom error message
---@return StringSchema New schema instance with regex validation
function StringSchema:Regex(pattern, message)
    return self:Refine(
        function(value) return string.match(value, pattern) ~= nil end,
        message or "String does not match pattern"
    )
end

---Trims whitespace from the string
---@return StringSchema New schema instance with trim transformation
function StringSchema:Trim()
    return self:Transform(function(value)
        return string.match(value, "^%s*(.-)%s*$")
    end)
end

---Converts string to lowercase
---@return StringSchema New schema instance with lowercase transformation
function StringSchema:ToLowerCase()
    return self:Transform(function(value)
        return string.lower(value)
    end)
end

---Converts string to uppercase
---@return StringSchema New schema instance with uppercase transformation
function StringSchema:ToUpperCase()
    return self:Transform(function(value)
        return string.upper(value)
    end)
end

---@class NumberSchema : Schema
---@field new fun(self: NumberSchema, options: table?): NumberSchema
local NumberSchema = {}
NumberSchema.__index = NumberSchema
setmetatable(NumberSchema, { __index = Schema })

---Creates a new NumberSchema instance
---@param options table? Optional configuration options
---@return NumberSchema
function NumberSchema:new(options)
    local obj = Schema.new(self, "number", options)
    setmetatable(obj, self)
    ---@cast obj NumberSchema
    return obj
end

---Sets minimum value constraint
---@param value number Minimum value required
---@param message string? Optional custom error message
---@return NumberSchema New schema instance with constraint added
function NumberSchema:Min(value, message)
    return self:Refine(
        function(num) return num >= value end,
        message or string.format("Number must be at least %s", tostring(value))
    )
end

---Sets maximum value constraint
---@param value number Maximum value allowed
---@param message string? Optional custom error message
---@return NumberSchema New schema instance with constraint added
function NumberSchema:Max(value, message)
    return self:Refine(
        function(num) return num <= value end,
        message or string.format("Number must be at most %s", tostring(value))
    )
end

---Validates that number is an integer
---@param message string? Optional custom error message
---@return NumberSchema New schema instance with integer validation
function NumberSchema:Int(message)
    return self:Refine(
        function(num) return num == math.floor(num) end,
        message or "Number must be an integer"
    )
end

---Validates that number is positive (> 0)
---@param message string? Optional custom error message
---@return NumberSchema New schema instance with positive validation
function NumberSchema:Positive(message)
    return self:Refine(
        function(num) return num > 0 end,
        message or "Number must be positive"
    )
end

---Validates that number is negative (< 0)
---@param message string? Optional custom error message
---@return NumberSchema New schema instance with negative validation
function NumberSchema:Negative(message)
    return self:Refine(
        function(num) return num < 0 end,
        message or "Number must be negative"
    )
end

---Validates that number is non-negative (>= 0)
---@param message string? Optional custom error message
---@return NumberSchema New schema instance with non-negative validation
function NumberSchema:NonNegative(message)
    return self:Refine(
        function(num) return num >= 0 end,
        message or "Number must be non-negative"
    )
end

---Validates that number is non-positive (<= 0)
---@param message string? Optional custom error message
---@return NumberSchema New schema instance with non-positive validation
function NumberSchema:NonPositive(message)
    return self:Refine(
        function(num) return num <= 0 end,
        message or "Number must be non-positive"
    )
end

---Validates that number is finite (not infinity or NaN)
---@param message string? Optional custom error message
---@return NumberSchema New schema instance with finite validation
function NumberSchema:Finite(message)
    return self:Refine(
        function(num) return num ~= math.huge and num ~= -math.huge and num == num end,
        message or "Number must be finite"
    )
end

---@class BooleanSchema : Schema
---@field new fun(self: BooleanSchema, options: table?): BooleanSchema
local BooleanSchema = {}
BooleanSchema.__index = BooleanSchema
setmetatable(BooleanSchema, { __index = Schema })

---Creates a new BooleanSchema instance
---@param options table? Optional configuration options
---@return BooleanSchema
function BooleanSchema:new(options)
    local obj = Schema.new(self, "boolean", options)
    setmetatable(obj, self)
    ---@cast obj BooleanSchema
    return obj
end

-- Function Schema
---@class FunctionSchema : Schema
local FunctionSchema = {}
FunctionSchema.__index = FunctionSchema
setmetatable(FunctionSchema, { __index = Schema })

--- Create a new FunctionSchema instance
---@param options table|nil
---@return FunctionSchema
function FunctionSchema:new(options)
    local obj = Schema.new(self, "function", options)
    setmetatable(obj, self)
    ---@cast obj FunctionSchema
    return obj
end

--- Set function arity (number of parameters)
---@param count number
---@param message string|nil
---@return FunctionSchema
function FunctionSchema:Arity(count, message)
    return self:Refine(
        function(func)
            local info = debug.getinfo(func)
            return info and info.nparams == count
        end,
        message or string.format("Function must have exactly %d parameters", count)
    )
end

-- Table Schema
---@class TableSchema : Schema
---@field _shape table<string, Schema>|nil
---@field _strict boolean
local TableSchema = {}
TableSchema.__index = TableSchema
setmetatable(TableSchema, { __index = Schema })

--- Create a new TableSchema instance
---@param options table|nil
---@return TableSchema
function TableSchema:new(options)
    local obj = Schema.new(self, "table", options)
    ---@cast obj TableSchema
    obj._shape = nil
    obj._strict = false
    setmetatable(obj, self)
    return obj
end

--- Make the table schema strict (disallow unknown keys)
---@return TableSchema
function TableSchema:Strict()
    local new = self:_clone()
    ---@cast new TableSchema
    new._strict = true
    return new
end

--- Validate the type (table or object)
---@param value any
---@param path table<number, string>
---@param error ZError
---@return table
function TableSchema:_validateType(value, path, error)
    if self._shape then
        return self:_validateObject(value, path, error)
    end
    return { success = true, data = value }
end

--- Validate an object against the defined shape
---@param value any
---@param path table<number, string>
---@param error ZError
---@return table
function TableSchema:_validateObject(value, path, error)
    local result = {}
    local hasErrors = false

    -- Validate known keys
    for key, schema in pairs(self._shape) do
        local newPath = {}
        for i = 1, #path do
            newPath[i] = path[i]
        end
        newPath[#newPath + 1] = key

        local fieldResult = schema:SafeParse(value[key], newPath)
        if fieldResult.success then
            result[key] = fieldResult.data
        else
            hasErrors = true
            for i = 1, #fieldResult.error.issues do
                local issue = fieldResult.error.issues[i]
                error.issues[#error.issues + 1] = issue
            end
        end
    end

    -- Handle unknown keys
    if self._strict then
        for key, _ in pairs(value) do
            if not self._shape[key] then
                local newPath = {}
                for i = 1, #path do
                    newPath[i] = path[i]
                end
                newPath[#newPath + 1] = key
                error:addIssue(newPath, "unrecognized_keys", "Unrecognized key", key)
                hasErrors = true
            end
        end
    else
        -- Copy unknown keys in non-strict mode
        for key, val in pairs(value) do
            if not self._shape[key] then
                result[key] = val
            end
        end
    end

    if hasErrors then
        return { success = false, error = error }
    end

    return { success = true, data = result }
end

-- Array Schema
---@class ArraySchema : Schema
---@field _elementSchema Schema
local ArraySchema = {}
ArraySchema.__index = ArraySchema
setmetatable(ArraySchema, { __index = Schema })

--- Create a new ArraySchema instance
---@param elementSchema Schema
---@param options table|nil
---@return ArraySchema
function ArraySchema:new(elementSchema, options)
    local obj = Schema.new(self, "table", options)
    ---@cast obj ArraySchema
    obj._elementSchema = elementSchema
    setmetatable(obj, self)
    return obj
end

--- Set minimum array length
---@param length number
---@param message string|nil
---@return ArraySchema
function ArraySchema:Min(length, message)
    return self:Refine(
        function(arr) return #arr >= length end,
        message or string.format("Array must have at least %d elements", length)
    )
end

--- Set maximum array length
---@param length number
---@param message string|nil
---@return ArraySchema
function ArraySchema:Max(length, message)
    return self:Refine(
        function(arr) return #arr <= length end,
        message or string.format("Array must have at most %d elements", length)
    )
end

--- Set exact array length
---@param length number
---@param message string|nil
---@return ArraySchema
function ArraySchema:Length(length, message)
    return self:Refine(
        function(arr) return #arr == length end,
        message or string.format("Array must have exactly %d elements", length)
    )
end

--- Ensure array is not empty
---@param message string|nil
---@return ArraySchema
function ArraySchema:NonEmpty(message)
    return self:Refine(
        function(arr) return #arr > 0 end,
        message or "Array must not be empty"
    )
end

--- Validate the array type and elements
---@param value any
---@param path table<number, string>
---@param error ZError
---@return table
function ArraySchema:_validateType(value, path, error)
    -- Check if it's array-like (has consecutive integer keys starting from 1)
    local length = #value
    for i = 1, length do
        if value[i] == nil then
            error:addIssue(path, "invalid_type", "Expected array, received table with gaps", "table")
            return { success = false, error = error }
        end
    end

    -- Validate each element
    local result = {}
    local hasErrors = false

    for i = 1, length do
        local newPath = {}
        for j = 1, #path do
            newPath[j] = path[j]
        end
        newPath[#newPath + 1] = i

        local elementResult = self._elementSchema:SafeParse(value[i], newPath)
        if elementResult.success then
            result[i] = elementResult.data
        else
            hasErrors = true
            for j = 1, #elementResult.error.issues do
                local issue = elementResult.error.issues[j]
                error.issues[#error.issues + 1] = issue
            end
        end
    end

    if hasErrors then
        return { success = false, error = error }
    end

    return { success = true, data = result }
end

---@class SanitizerModule
---@field String fun(options: table?): StringSchema
---@field Number fun(options: table?): NumberSchema
---@field Boolean fun(options: table?): BooleanSchema
---@field Func fun(options: table?): FunctionSchema
---@field Table fun(options: table?): TableSchema
---@field Object fun(shape: table<string, Schema>): TableSchema
---@field Array fun(elementSchema: Schema): ArraySchema
---@field Literal fun(value: any): Schema
---@field Union fun(schemas: Schema[]): Schema
---@field Any fun(): Schema
---@field Null fun(): Schema
---@field Userdata fun(): Schema
---@field Thread fun(): Schema
---@field Coerce table
Z = {}

---Creates a string validation schema
---@param options table? Optional configuration options
---@return StringSchema
Z.String = function(options)
    return StringSchema:new(options)
end

---Creates a number validation schema
---@param options table? Optional configuration options
---@return NumberSchema
Z.Number = function(options)
    return NumberSchema:new(options)
end

---Creates a boolean validation schema
---@param options table? Optional configuration options
---@return BooleanSchema
Z.Boolean = function(options)
    return BooleanSchema:new(options)
end

---Creates a function validation schema
---@param options table? Optional configuration options
---@return FunctionSchema
Z.Func = function(options)
    return FunctionSchema:new(options)
end

---Creates a table validation schema
---@param options table? Optional configuration options
---@return TableSchema
Z.Table = function(options)
    return TableSchema:new(options)
end

---Creates an object validation schema with specific shape
---@param shape table<string, Schema> Object shape definition
---@return TableSchema
Z.Object = function(shape)
    local schema = TableSchema:new()
    schema._shape = shape
    return schema
end

---Creates an array validation schema
---@param elementSchema Schema Schema for validating array elements
---@return ArraySchema
Z.Array = function(elementSchema)
    return ArraySchema:new(elementSchema)
end

---Creates a literal value validation schema
---@param value any The exact value to match
---@return Schema
Z.Literal = function(value)
    return Schema:new(type(value)):Refine(
        function(v) return v == value end,
        string.format("Expected literal value %s", tostring(value))
    )
end

--- Factory function to create a union schema that accepts any of the provided schemas
---@param schemas table<number, Schema> Array of schemas to union
---@return Schema
Z.Union = function(schemas)
    local unionSchema = Schema:new("union")

    function unionSchema:SafeParse(value, path)
        local errors = {}

        for i = 1, #schemas do
            local schema = schemas[i]
            local result = schema:SafeParse(value, path)
            if result.success then
                return result
            else
                errors[#errors + 1] = result.error
            end
        end

        local error = ZError:new()
        error:addIssue(path, "invalid_union", "Invalid input", type(value))
        return { success = false, error = error }
    end

    return unionSchema
end

--- Factory function to create an any schema that accepts any value
---@return Schema
Z.Any = function()
    local anySchema = Schema:new("any")

    function anySchema:_validateType(value, path, error)
        return { success = true, data = value }
    end

    function anySchema:SafeParse(value, path)
        path = path or {}
        local error = ZError:new()

        -- Handle undefined/nil values
        if value == nil then
            if self._optional then
                if self._hasDefault then
                    value = self._default
                else
                    value = nil
                end
            elseif self._nullable then
                value = nil
            elseif self._hasDefault then
                value = self._default
            end
        end

        -- Custom refinements
        for i = 1, #self._refinements do
            local refinement = self._refinements[i]
            if not refinement.predicate(value) then
                error:addIssue(path, "custom", refinement.message, value)
                return { success = false, error = error }
            end
        end

        -- Transform
        if self._transform then
            value = self._transform(value)
        end

        return { success = true, data = value }
    end

    return anySchema
end

--- Factory function to create a null/nil schema
---@return Schema
Z.Null = function()
    return Schema:new("nil")
end

--- Factory function to create a userdata schema
---@return Schema
Z.Userdata = function()
    return Schema:new("userdata")
end

--- Factory function to create a thread schema
---@return Schema
Z.Thread = function()
    return Schema:new("thread")
end

-- Type coercion helpers
---@class Z.Coerce
Z.Coerce = {}

--- Factory function to create a string coercion schema
---@return Schema
Z.Coerce.String = function()
    return Z.Any():Transform(tostring)
end

--- Factory function to create a number coercion schema
---@return Schema
Z.Coerce.Number = function()
    return Z.Any():Refine(function(value)
        return tonumber(value) ~= nil
    end, "Cannot coerce to number"):Transform(function(value)
        return tonumber(value)
    end)
end

--- Factory function to create a boolean coercion schema
---@return Schema
Z.Coerce.Boolean = function()
    return Z.Any():Transform(function(value)
        if type(value) == "boolean" then
            return value
        elseif type(value) == "string" then
            local lower = string.lower(value)
            if lower == "true" or lower == "1" or lower == "yes" then
                return true
            elseif lower == "false" or lower == "0" or lower == "no" then
                return false
            end
        elseif type(value) == "number" then
            return value ~= 0
        end

        return nil -- Will be caught as invalid if needed
    end)
end

-- Done for require(...) compatibility while running the tests
return Z
