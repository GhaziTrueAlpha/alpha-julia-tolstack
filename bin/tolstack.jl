#!/usr/bin/env julia
using Printf
include(joinpath(@__DIR__, "..", "src", "ToleranceStack.jl"))
using .ToleranceStack

clean(x::Float64) = abs(x) < 5e-7 ? 0.0 : x

function usage()
    println("tolstack - worst-case tolerance stack-up analyzer")
    println("usage: julia --project=. bin/tolstack.jl [--json] <expression> <name=nominal+-tol> ...")
    println("example: julia --project=. bin/tolstack.jl \"shaft - bore\" \"shaft=12.00+-0.02\" \"bore=12.05+-0.03\"")
    println("exit codes: 0 ok, 2 usage or evaluation error")
end

function parse_var(spec::AbstractString)
    idx = findfirst('=', spec)
    idx === nothing && throw(ArgumentError("variable spec must look like name=nominal+-tol: $spec"))
    name = strip(spec[1:prevind(spec, idx)])
    rhs = strip(spec[nextind(spec, idx):end])
    isempty(name) && throw(ArgumentError("missing variable name in: $spec"))
    (isletter(first(name)) || first(name) == '_') && all(c -> isletter(c) || isdigit(c) || c == '_', name) || throw(ArgumentError("invalid variable name: $name"))
    parts = split(rhs, "+-")
    length(parts) == 2 || throw(ArgumentError("expected nominal+-tol in: $spec"))
    center = tryparse(Float64, strip(parts[1]))
    tol = tryparse(Float64, strip(parts[2]))
    (center === nothing || tol === nothing) && throw(ArgumentError("non-numeric value in: $spec"))
    (isnan(center) || isinf(center) || isnan(tol) || isinf(tol)) && throw(ArgumentError("value must be finite in: $spec"))
    return String(name) => symmetric(center, tol)
end

function main(args)
    json = false
    positional = String[]
    for a in args
        if a == "--json"
            json = true
        elseif a == "-h" || a == "--help"
            usage()
            return 0
        else
            push!(positional, a)
        end
    end
    if length(positional) < 1
        usage()
        return 2
    end
    expr = positional[1]
    vars = Dict{String,Interval}()
    for spec in positional[2:end]
        try
            k, v = parse_var(spec)
            haskey(vars, k) && throw(ArgumentError("duplicate variable: $k"))
            vars[k] = v
        catch err
            println(stderr, "tolstack: ", sprint(showerror, err))
            return 2
        end
    end
    local res
    try
        res = stackup(expr, vars)
    catch err
        println(stderr, "tolstack: ", sprint(showerror, err))
        return 2
    end
    if json
        @printf("""{"nominal":%.6f,"min":%.6f,"max":%.6f,"halfwidth":%.6f}\n""", clean(res.nominal), clean(res.min), clean(res.max), clean(res.halfwidth))
    else
        @printf("nominal   %.6f\n", clean(res.nominal))
        @printf("min       %.6f\n", clean(res.min))
        @printf("max       %.6f\n", clean(res.max))
        @printf("span      %.6f\n", clean(res.max - res.min))
    end
    return 0
end

exit(main(ARGS))
