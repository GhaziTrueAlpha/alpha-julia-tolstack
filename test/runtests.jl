using Test
include(joinpath(@__DIR__, "..", "src", "ToleranceStack.jl"))
using .ToleranceStack

@testset "interval arithmetic" begin
    a = symmetric(10.0, 0.5)
    @test a.lo ≈ 9.5 && a.hi ≈ 10.5
    @test nominal(a) ≈ 10.0
    @test halfwidth(a) ≈ 0.5
    @test span(a) ≈ 1.0
    @test (a + symmetric(2.0, 0.25)).lo ≈ 11.25
    @test (a - symmetric(2.0, 0.25)).hi ≈ 8.75
    @test (symmetric(3.0, 0.5) * symmetric(2.0, 0.1)).hi ≈ 3.6
    @test (symmetric(3.0, 0.5) * symmetric(-2.0, 0.1)).lo ≈ -6.3
    @test (Interval(-2.0, 3.0)^2).hi ≈ 9.0
    @test (Interval(-2.0, 3.0)^2).lo ≈ 0.0
    @test (Interval(2.0, 3.0)^(-1)).hi ≈ 0.5
    @test (2 * a + 1).lo ≈ 20.0
    @test_throws DomainError Interval(-1.0, 1.0)^(-1)
    @test_throws DomainError Interval(-1.0, 1.0) / Interval(-2.0, 2.0)
    @test_throws ArgumentError Interval(2.0, 1.0)
    @test_throws ArgumentError symmetric(1.0, -0.1)
    @test_throws ArgumentError Interval(NaN, 1.0)
    @test_throws ArgumentError symmetric(Inf, 0.1)
end

@testset "expression parser" begin
    vars = Dict("a" => symmetric(10.0, 0.2), "b" => symmetric(4.0, 0.1))
    r = stackup("a - b", vars)
    @test r.nominal ≈ 6.0
    @test r.min ≈ 10.0 - 0.2 - (4.0 + 0.1)
    @test r.max ≈ 10.0 + 0.2 - (4.0 - 0.1)
    @test stackup("(a + b) * 2", vars).nominal ≈ 28.0
    @test stackup("a + 3 * 2", vars).nominal ≈ 16.0
    @test stackup("-a^2", vars).max ≈ -(9.8)^2
    @test stackup("sqrt(a)", vars).hi ≈ sqrt(10.2)
    @test stackup("abs(-a)", vars).hi ≈ 10.2
    @test stackup("2.5e1 - a", vars).nominal ≈ 15.0
    @test_throws ArgumentError parse_expression("a + missing", vars)
    @test_throws ArgumentError parse_expression("a +", vars)
    @test_throws ArgumentError parse_expression("a @ b", vars)
    @test_throws ArgumentError parse_expression("a ^ 1.5", vars)
    @test_throws ArgumentError parse_expression("", vars)
end
