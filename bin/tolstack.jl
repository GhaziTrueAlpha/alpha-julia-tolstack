#!/usr/bin/env julia
using Printf
include(joinpath(@__DIR__, "..", "src", "ToleranceStack.jl"))
using .ToleranceStack

function usage()
    println("tolstack - worst-case tolerance stack-up analyzer")
    println("usage: julia --project=. bin/tolstack.jl <expression> <name=nominal+-tol> ...")
    println("example: julia --project=. bin/tolstack.jl \"shaft - bore\" \"shaft=12.00+-0.02\" \"bore=12.05+-0.03\"")
end

function parse_var(spec::AbstractString)
    idx = findfirst('=', spec)
    idx === nothing && throw(ArgumentError("variable spec must look like name=nominal+-tol: $spec"))
    name = strip(spec[1:prevind(spec, idx)])
    rhs = strip(spec[nextind(spec, idx):end])
    parts = split(rhs, "+-")
    length(parts) == 2 || throw(ArgumentError("expected nominal+-tol in: $spec"))
    center = parse(Float64, strip(parts[1]))
    tol = parse(Float64, strip(parts[2]))
    return String(name) => symmetric(center, tol)
end

function main(args)
    if isempty(args) || args[1] == "-h" || args[1] == "--help"
        usage()
        return isempty(args) ? 2 : 0
    end
    expr = args[1]
    vars = Dict{String,Interval}()
    for spec in args[2:end]
        k, v = parse_var(spec)
        vars[k] = v
    end
    res = stackup(expr, vars)
    @printf("nominal   %.6f\n", res.nominal)
    @printf("min       %.6f\n", res.min)
    @printf("max       %.6f\n", res.max)
    @printf("span      %.6f\n", res.max - res.min)
    return 0
end

exit(main(ARGS))
