#!/usr/bin/env julia
using Printf
include(joinpath(@__DIR__, "..", "src", "ToleranceStack.jl"))
using .ToleranceStack

clean(x::Float64) = abs(x) < 5e-7 ? 0.0 : x

function usage()
    println("tolstack - worst-case and statistical tolerance stack-up analyzer")
    println("usage: julia --project=. bin/tolstack.jl [--json] [--rss] [--sigma Z] <expression> <name=nominal+-tol> ...")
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
    rss = false
    sigma = 3.0
    positional = String[]
    i = 1
    while i <= length(args)
        a = args[i]
        if a == "--json"
            json = true
        elseif a == "--rss"
            rss = true
        elseif a == "--sigma"
            i += 1
            if i > length(args)
                println(stderr, "tolstack: --sigma needs a positive number")
                return 2
            end
            parsed = tryparse(Float64, args[i])
            if parsed === nothing || isnan(parsed) || isinf(parsed) || parsed <= 0
                println(stderr, "tolstack: --sigma needs a positive finite number")
                return 2
            end
            sigma = parsed
            rss = true
        elseif a == "-h" || a == "--help"
            usage()
            return 0
        else
            push!(positional, a)
        end
        i += 1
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
    local rss_res = nothing
    try
        res = stackup(expr, vars)
        if rss
            rss_res = stackup_rss(expr, vars, sigma)
        end
    catch err
        println(stderr, "tolstack: ", sprint(showerror, err))
        return 2
    end
    if json
        if rss
            @printf("""{"nominal":%.6f,"min":%.6f,"max":%.6f,"rssHalfwidth":%.6f,"rssMin":%.6f,"rssMax":%.6f,"sigma":%.3f}\n""",
                clean(res.nominal), clean(res.min), clean(res.max),
                clean(rss_res.rss_halfwidth), clean(rss_res.rss_min), clean(rss_res.rss_max), sigma)
        else
            @printf("""{"nominal":%.6f,"min":%.6f,"max":%.6f,"halfwidth":%.6f}\n""",
                clean(res.nominal), clean(res.min), clean(res.max), clean(res.halfwidth))
        end
    else
        @printf("nominal   %.6f\n", clean(res.nominal))
        @printf("min       %.6f\n", clean(res.min))
        @printf("max       %.6f\n", clean(res.max))
        @printf("span      %.6f\n", clean(res.max - res.min))
        if rss
            @printf("rss +/-   %.6f (%.1f sigma)  range [%.6f, %.6f]\n",
                clean(rss_res.rss_halfwidth), sigma, clean(rss_res.rss_min), clean(rss_res.rss_max))
            println("sensitivity:")
            for c in rss_res.contributions
                @printf("  %-12s d=%.4f  halfwidth=%.4f  contribution=%.4f\n", c.name, c.sensitivity, c.halfwidth, c.contribution)
            end
        end
    end
    return 0
end

exit(main(ARGS))
