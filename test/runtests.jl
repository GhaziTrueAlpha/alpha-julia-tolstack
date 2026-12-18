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
    @test_throws ArgumentError parse_expression("a + missing", vars, x -> Interval(x, x))
    @test_throws ArgumentError parse_expression("a +", vars, x -> Interval(x, x))
    @test_throws ArgumentError parse_expression("a @ b", vars, x -> Interval(x, x))
    @test_throws ArgumentError parse_expression("a ^ 1.5", vars, x -> Interval(x, x))
    @test_throws ArgumentError parse_expression("", vars, x -> Interval(x, x))
end

@testset "rss sensitivity" begin
    vars = Dict("shaft" => symmetric(12.0, 0.02), "bore" => symmetric(12.05, 0.03))
    r = stackup_rss("shaft - bore", vars, 3.0)
    @test r.nominal ≈ -0.05
    @test r.worst_min ≈ -0.10
    @test abs(r.worst_max) < 1e-12
    @test r.rss_halfwidth ≈ 3.0 * sqrt(0.02^2 + 0.03^2)
    @test length(r.contributions) == 2
    @test r.contributions[1].name == "bore"
    @test r.contributions[1].sensitivity ≈ -1.0
    @test r.contributions[2].name == "shaft"
    @test r.contributions[2].sensitivity ≈ 1.0
    area = stackup_rss("a * b", Dict("a" => symmetric(3.0, 0.1), "b" => symmetric(2.0, 0.2)), 2.0)
    @test area.nominal ≈ 6.0
    @test area.contributions[1].sensitivity ≈ 2.0
    @test area.contributions[2].sensitivity ≈ 3.0
    @test area.rss_halfwidth ≈ 2.0 * sqrt((2.0 * 0.1)^2 + (3.0 * 0.2)^2)
    @test_throws ArgumentError stackup_rss("a", Dict("a" => symmetric(1.0, 0.1)), 0.0)
    @test_throws ArgumentError stackup_rss("a", Dict("a" => symmetric(1.0, 0.1)), Inf)
    @test_throws DomainError stackup_rss("sqrt(a)", Dict("a" => symmetric(0.0, 0.5)), 3.0)
    constant = stackup_rss("sqrt(2) + a", Dict("a" => symmetric(0.0, 0.0)), 3.0)
    @test constant.nominal ≈ sqrt(2.0)
    @test constant.rss_halfwidth ≈ 0.0
end
