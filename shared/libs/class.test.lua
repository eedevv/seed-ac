--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

--[[ Class Library — boot tests ]]--
-- Runs assertion-based tests at resource boot (DEV only). Failure logs via IO
-- but never aborts startup — these are sanity checks, not production guards.
--
-- LSP diagnostics are disabled here: the tests exercise the dynamic class
-- system (auto-wrapped Foo:New, instance methods injected via metatable, etc.)
-- which Lua's static analyzer can't follow without verbose ---@class annotations
-- on every fixture. The runtime asserts cover the behaviour anyway.

---@diagnostic disable: undefined-field, need-check-nil, param-type-mismatch, missing-parameter

if not DEV then
    return
end

local results = { passed = 0, failed = 0, failures = {} }

local function it(name, fn)
    local ok, err = pcall(fn)
    if ok then
        results.passed = results.passed + 1
    else
        results.failed = results.failed + 1
        results.failures[#results.failures + 1] = ('  - %s\n      %s'):format(name, tostring(err))
    end
end

local function expect(cond, msg)
    if not cond then
        error(msg or 'assertion failed', 2)
    end
end

-- ============================================================================
-- 1. Vanilla class (no parent)
-- ============================================================================
it('vanilla: function Foo:New is auto-wrapped, type() and Foo.New both work', function()
    local Foo = Class.Define('ClassTest_Foo')
    function Foo:New(a)
        self.a = a
    end

    local x = Foo.New(42)
    expect(type(x) == 'ClassTest_Foo', ('expected type Foo, got %s'):format(type(x)))
    expect(x.a == 42, 'expected a == 42')

    local y = Foo(7) -- via __call
    expect(type(y) == 'ClassTest_Foo', '__call returned wrong type')
    expect(y.a == 7, '__call did not run :New body')

    expect(Class.IsClass(Foo), 'IsClass(Foo) should be true')
    expect(Class.IsInstance(x), 'IsInstance(x) should be true')
    expect(Class.GetClass(x) == Foo, 'GetClass(x) should be Foo')
    expect(x:getClassName() == 'ClassTest_Foo', 'getClassName broken')
end)

-- ============================================================================
-- 2. Single inheritance with default arg-forwarding
-- ============================================================================
it('inheritance: child :New runs after parent :New, args forwarded', function()
    local Parent = Class.Define('ClassTest_Parent')
    function Parent:New(a, b)
        self.parentA = a
        self.parentB = b
    end
    function Parent:Greet()
        return 'parent'
    end

    local Child = Class.Define('ClassTest_Child', { extends = Parent })
    function Child:New(a, b)
        self.childB = b
    end

    local c = Child.New(1, 2)
    expect(c.parentA == 1, 'parent :New did not see arg a')
    expect(c.parentB == 2, 'parent :New did not see arg b')
    expect(c.childB == 2, 'child :New did not run')
    expect(type(c) == 'ClassTest_Child', 'type should be Child')
    expect(c:isA('ClassTest_Parent'), 'isA(string Parent) should be true')
    expect(c:isA(Parent), 'isA(class Parent) should be true')
    expect(c:Greet() == 'parent', 'inherited method lookup broken')
    expect(Child.Super == Parent, 'Child.Super should be Parent')
end)

-- ============================================================================
-- 3. Single inheritance with `super = transform`
-- ============================================================================
it('super-transform: args remapped before parent :New', function()
    local P = Class.Define('ClassTest_P')
    function P:New(name, kind)
        self.name = name
        self.kind = kind
    end

    local C = Class.Define('ClassTest_C', {
        extends = P,
        super = function(name) return name, 'derived' end,
    })
    function C:New(name)
        self.label = name .. '!'
    end

    local c = C.New('alpha')
    expect(c.name == 'alpha', 'name forwarded')
    expect(c.kind == 'derived', 'kind injected by super transform')
    expect(c.label == 'alpha!', 'child body ran')
end)

-- ============================================================================
-- 4. Three-level chain + super-method calls
-- ============================================================================
it('chain: A->B->C, super-method dispatch lands on right ancestor', function()
    local A = Class.Define('ClassTest_A')
    function A:New() self.tag = 'A' end
    function A:Speak() return 'A' end

    local B = Class.Define('ClassTest_B', { extends = A })
    function B:New() self.tag = self.tag .. '+B' end
    function B:Speak() return B.Super.Speak(self) .. '+B' end

    local C = Class.Define('ClassTest_C', { extends = B })
    function C:New() self.tag = self.tag .. '+C' end
    function C:Speak() return C.Super.Speak(self) .. '+C' end

    local c = C.New()
    expect(c.tag == 'A+B+C', ('expected tag A+B+C, got %s'):format(c.tag))
    expect(c:Speak() == 'A+B+C', ('expected speak A+B+C, got %s'):format(c:Speak()))

    expect(c:isA('ClassTest_A'), 'isA(grandparent) should be true')
    expect(c:isA('ClassTest_B'), 'isA(parent) should be true')
    expect(c:isA('ClassTest_C'), 'isA(self) should be true')
    expect(not c:isA('ClassTest_NotAncestor'), 'isA on unrelated class should be false')
end)

-- ============================================================================
-- 5. Manual mode (full author control)
-- ============================================================================
it('manual: function X.New is NOT wrapped, user does allocation explicitly', function()
    local Base = Class.Define('ClassTest_ManualBase')
    function Base:New(x) self.x = x end

    local M = Class.Define('ClassTest_Manual', { extends = Base, manual = true })
    function M.New(x, y)
        local self = M:Adopt(M.Super.New(x))
        self.y = y
        return self
    end

    local m = M.New(10, 20)
    expect(m.x == 10, 'parent New did not run')
    expect(m.y == 20, 'manual New body did not run')
    expect(type(m) == 'ClassTest_Manual', 'manual class instance type wrong')
end)

-- ============================================================================
-- 6. Abstract class
-- ============================================================================
it('abstract: blocks instantiation until driver defines :New', function()
    local Abs = Class.Define('ClassTest_Abs', { abstract = true })

    local ok = pcall(function() Abs(1, 2) end)
    expect(not ok, 'abstract Foo() should error')

    local ok2 = pcall(function() Abs:NewInstance() end)
    expect(not ok2, 'abstract Foo:NewInstance() should error')

    local ok3 = pcall(function() Abs:Adopt({}) end)
    expect(not ok3, 'abstract Foo:Adopt() should error')

    -- Driver loads later
    function Abs:New(v) self.v = v end

    local x = Abs.New('hello')
    expect(x.v == 'hello', 'after driver loads, instantiation should work')
    expect(type(x) == 'ClassTest_Abs', 'type after driver should be Abs')
end)

-- ============================================================================
-- 7. Mixin
-- ============================================================================
it('mixin: methods copied at definition, last wins on collision', function()
    local M1 = { Foo = function() return 'm1.Foo' end, Bar = function() return 'm1.Bar' end }
    local M2 = { Bar = function() return 'm2.Bar' end, Baz = function() return 'm2.Baz' end }

    local K = Class.Define('ClassTest_Mixed', { mixins = { M1, M2 } })
    function K:New() end

    local k = K.New()
    expect(k:Foo() == 'm1.Foo', 'M1.Foo missing')
    expect(k:Bar() == 'm2.Bar', 'M2 should win on Bar collision')
    expect(k:Baz() == 'm2.Baz', 'M2.Baz missing')
end)

-- ============================================================================
-- 8. Extension + EmitHook
-- ============================================================================
it('extension: methods added, hooks fire in registration order', function()
    local E = Class.Define('ClassTest_Ext')
    function E:New() self.calls = {} end

    local order = {}
    E:RegisterExtension({
        methods = { Touched = function(self) return 'ext1' end },
        hooks = { setup = function(self) order[#order + 1] = 'h1'; self.h1 = true end },
    })
    E:RegisterExtension({
        hooks = { setup = function(self) order[#order + 1] = 'h2'; self.h2 = true end },
    })

    local e = E.New()
    expect(e:Touched() == 'ext1', 'extension method missing')
    E:EmitHook('setup', e)
    expect(e.h1 == true, 'hook 1 did not run')
    expect(e.h2 == true, 'hook 2 did not run')
    expect(order[1] == 'h1' and order[2] == 'h2', 'hooks ran out of order')
end)

-- ============================================================================
-- 9. Tracked class
-- ============================================================================
it('tracked: array mode adds to Instances on each construction', function()
    local T = Class.Define('ClassTest_Tracked', { tracked = true })
    function T:New(id) self.id = id end

    expect(#T.Instances == 0, 'Instances should start empty')
    local a = T.New(1)
    local b = T.New(2)
    expect(#T.Instances == 2, ('expected 2 instances, got %d'):format(#T.Instances))
    expect(T.Instances[1] == a and T.Instances[2] == b, 'Instances out of order')
end)

it('tracked: function mode keys by extractor', function()
    local D = Class.Define('ClassTest_Dict', { tracked = function(self) return self.id end })
    function D:New(id) self.id = id end

    local x = D.New('k1')
    local y = D.New('k2')
    expect(D.Instances.k1 == x, 'dict tracking by id failed')
    expect(D.Instances.k2 == y, 'dict tracking by id failed')
end)

-- ============================================================================
-- 10. Final class
-- ============================================================================
it('final: cannot be extended', function()
    local F = Class.Define('ClassTest_Final', { final = true })
    function F:New() end

    local ok = pcall(function()
        Class.Define('ClassTest_FinalChild', { extends = F })
    end)
    expect(not ok, 'extending a final class should error')
end)

-- ============================================================================
-- Report
-- ============================================================================
if results.failed == 0 then
    IO.Info(('Class.test: %d/%d passed'):format(results.passed, results.passed))
else
    IO.Error(('Class.test: %d passed, %d failed'):format(results.passed, results.failed))
    for i = 1, #results.failures do
        IO.Error(results.failures[i])
    end
end
