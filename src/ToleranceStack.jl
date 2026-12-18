module ToleranceStack

export Interval, Dual, symmetric, nominal, halfwidth, span,
       parse_expression, stackup, stackup_rss

struct Interval
    lo::Float64
    hi::Float64
    function Interval(lo::Real, hi::Real)
        l = Float64(lo)
        h = Float64(hi)
        if !isfinite(l) || !isfinite(h)
            throw(ArgumentError("interval bounds must be finite"))
        end
        l <= h || throw(ArgumentError("interval requires lo <= hi"))
        new(l, h)
    end
end

function symmetric(center::Real, tol::Real)
    c = Float64(center)
    t = Float64(tol)
    !isfinite(c) && throw(ArgumentError("center must be finite"))
    !isfinite(t) && throw(ArgumentError("tolerance must be finite"))
    t >= 0 || throw(ArgumentError("tolerance must be non-negative"))
    return Interval(c - t, c + t)
end

nominal(a::Interval) = (a.lo + a.hi) / 2
halfwidth(a::Interval) = (a.hi - a.lo) / 2
span(a::Interval) = a.hi - a.lo

Base.:+(a::Interval, b::Interval) = Interval(a.lo + b.lo, a.hi + b.hi)
Base.:-(a::Interval, b::Interval) = Interval(a.lo - b.hi, a.hi - b.lo)
Base.:-(a::Interval) = Interval(-a.hi, -a.lo)

function Base.:*(a::Interval, b::Interval)
    p1 = a.lo * b.lo
    p2 = a.lo * b.hi
    p3 = a.hi * b.lo
    p4 = a.hi * b.hi
    return Interval(min(p1, p2, p3, p4), max(p1, p2, p3, p4))
end

function Base.:/(a::Interval, b::Interval)
    (b.lo <= 0.0 <= b.hi) && throw(DomainError(b, "division by an interval containing zero"))
    return a * Interval(1.0 / b.hi, 1.0 / b.lo)
end

function Base.:^(a::Interval, n::Integer)
    n == 0 && return Interval(1.0, 1.0)
    n < 0 && return Interval(1.0, 1.0) / a^(-n)
    if isodd(n)
        return Interval(a.lo^n, a.hi^n)
    end
    if a.lo <= 0.0 <= a.hi
        return Interval(0.0, max(a.lo^n, a.hi^n))
    end
    return Interval(min(a.lo^n, a.hi^n), max(a.lo^n, a.hi^n))
end

function Base.sqrt(a::Interval)
    a.lo < 0.0 && throw(DomainError(a, "sqrt of an interval with negative values"))
    return Interval(sqrt(max(a.lo, 0.0)), sqrt(a.hi))
end

function abs_value(a::Interval)
    a.lo >= 0.0 && return a
    a.hi <= 0.0 && return Interval(-a.hi, -a.lo)
    return Interval(0.0, max(-a.lo, a.hi))
end

Base.:+(a::Interval, c::Real) = a + Interval(Float64(c), Float64(c))
Base.:+(c::Real, a::Interval) = Interval(Float64(c), Float64(c)) + a
Base.:-(a::Interval, c::Real) = a - Interval(Float64(c), Float64(c))
Base.:-(c::Real, a::Interval) = Interval(Float64(c), Float64(c)) - a
Base.:*(a::Interval, c::Real) = a * Interval(Float64(c), Float64(c))
Base.:*(c::Real, a::Interval) = Interval(Float64(c), Float64(c)) * a
Base.:/(a::Interval, c::Real) = a / Interval(Float64(c), Float64(c))
Base.:/(c::Real, a::Interval) = Interval(Float64(c), Float64(c)) / a

struct Dual
    val::Float64
    grad::Dict{String,Float64}
end

function grad_add(g::Dict{String,Float64}, other::Dict{String,Float64}, scale::Float64)
    out = Dict{String,Float64}(k => v for (k, v) in g)
    for (k, v) in other
        out[k] = get(out, k, 0.0) + scale * v
    end
    return out
end

Base.:+(a::Dual, b::Dual) = Dual(a.val + b.val, grad_add(a.grad, b.grad, 1.0))
Base.:-(a::Dual, b::Dual) = Dual(a.val - b.val, grad_add(a.grad, b.grad, -1.0))
Base.:-(a::Dual) = Dual(-a.val, Dict{String,Float64}(k => -v for (k, v) in a.grad))
Base.:*(a::Dual, b::Dual) = Dual(a.val * b.val, grad_add(Dict{String,Float64}(k => v * b.val for (k, v) in a.grad), b.grad, a.val))

function Base.:/(a::Dual, b::Dual)
    b.val == 0.0 && throw(DomainError(b.val, "division by zero in sensitivity pass"))
    g = Dict{String,Float64}(k => v / b.val for (k, v) in a.grad)
    return Dual(a.val / b.val, grad_add(g, b.grad, -a.val / (b.val * b.val)))
end

function Base.:^(a::Dual, n::Integer)
    n == 0 && return Dual(1.0, Dict{String,Float64}())
    n < 0 && return Dual(1.0, Dict{String,Float64}()) / a^(-n)
    scale = n * a.val^(n - 1)
    return Dual(a.val^n, Dict{String,Float64}(k => v * scale for (k, v) in a.grad))
end

function Base.sqrt(a::Dual)
    a.val < 0.0 && throw(DomainError(a.val, "sqrt of a negative value"))
    a.val == 0.0 && any(v -> !iszero(v), values(a.grad)) && throw(DomainError(a.val, "sqrt derivative is undefined at zero"))
    scale = a.val == 0.0 ? 0.0 : 1.0 / (2.0 * sqrt(a.val))
    return Dual(sqrt(a.val), Dict{String,Float64}(k => v * scale for (k, v) in a.grad))
end

abs_value(a::Dual) = a.val < 0.0 ? -a : a

struct Token
    kind::Symbol
    text::String
end

mutable struct Parser
    tokens::Vector{Token}
    pos::Int
end

function tokenize(expr::AbstractString)
    tokens = Token[]
    i = firstindex(expr)
    n = lastindex(expr)
    while i <= n
        c = expr[i]
        if isspace(c)
            i = nextind(expr, i)
        elseif isdigit(c) || (c == '.' && i < n && isdigit(expr[nextind(expr, i)]))
            j = i
            while j <= n && (isdigit(expr[j]) || expr[j] == '.')
                j = nextind(expr, j)
            end
            if j <= n && (expr[j] == 'e' || expr[j] == 'E')
                k = nextind(expr, j)
                if k <= n && (expr[k] == '+' || expr[k] == '-')
                    k = nextind(expr, k)
                end
                while k <= n && isdigit(expr[k])
                    k = nextind(expr, k)
                end
                j = k
            end
            push!(tokens, Token(:num, String(expr[i:prevind(expr, j)])))
            i = j
        elseif isletter(c) || c == '_'
            j = i
            while j <= n && (isletter(expr[j]) || isdigit(expr[j]) || expr[j] == '_')
                j = nextind(expr, j)
            end
            push!(tokens, Token(:id, String(expr[i:prevind(expr, j)])))
            i = j
        elseif c in ('+', '-', '*', '/', '^', '(', ')')
            push!(tokens, Token(:op, string(c)))
            i = nextind(expr, i)
        else
            throw(ArgumentError("unexpected character '$(c)' at position $(i)"))
        end
    end
    return tokens
end

peek_token(p::Parser) = p.pos <= length(p.tokens) ? p.tokens[p.pos] : nothing

function take_token(p::Parser)
    t = peek_token(p)
    t === nothing && throw(ArgumentError("unexpected end of expression"))
    p.pos += 1
    return t
end

function parse_sum(p::Parser, vars, makeconst)
    val = parse_product(p, vars, makeconst)
    while true
        t = peek_token(p)
        t === nothing && break
        if t.kind == :op && (t.text == "+" || t.text == "-")
            take_token(p)
            rhs = parse_product(p, vars, makeconst)
            val = t.text == "+" ? val + rhs : val - rhs
        else
            break
        end
    end
    return val
end

function parse_product(p::Parser, vars, makeconst)
    val = parse_unary(p, vars, makeconst)
    while true
        t = peek_token(p)
        t === nothing && break
        if t.kind == :op && (t.text == "*" || t.text == "/")
            take_token(p)
            rhs = parse_unary(p, vars, makeconst)
            val = t.text == "*" ? val * rhs : val / rhs
        else
            break
        end
    end
    return val
end

function parse_unary(p::Parser, vars, makeconst)
    t = peek_token(p)
    t === nothing && throw(ArgumentError("unexpected end of expression"))
    if t.kind == :op && t.text == "-"
        take_token(p)
        return -parse_unary(p, vars, makeconst)
    elseif t.kind == :op && t.text == "+"
        take_token(p)
        return parse_unary(p, vars, makeconst)
    end
    return parse_power(p, vars, makeconst)
end

function parse_power(p::Parser, vars, makeconst)
    base = parse_primary(p, vars, makeconst)
    t = peek_token(p)
    if t !== nothing && t.kind == :op && t.text == "^"
        take_token(p)
        et = take_token(p)
        et.kind == :num || throw(ArgumentError("exponent must be a number"))
        expo = tryparse(Int, et.text)
        expo === nothing && throw(ArgumentError("exponent must be an integer, got $(et.text)"))
        return base ^ expo
    end
    return base
end

function parse_primary(p::Parser, vars, makeconst)
    t = take_token(p)
    if t.kind == :num
        v = tryparse(Float64, t.text)
        v === nothing && throw(ArgumentError("invalid number '$(t.text)'"))
        isfinite(v) || throw(ArgumentError("number out of range '$(t.text)'"))
        return makeconst(v)
    elseif t.kind == :id
        nt = peek_token(p)
        if nt !== nothing && nt.kind == :op && nt.text == "("
            take_token(p)
            arg = parse_sum(p, vars, makeconst)
            ct = take_token(p)
            (ct.kind == :op && ct.text == ")") || throw(ArgumentError("expected ')' after argument to $(t.text)"))
            if t.text == "sqrt"
                return sqrt(arg)
            elseif t.text == "abs"
                return abs_value(arg)
            else
                throw(ArgumentError("unknown function '$(t.text)'"))
            end
        end
        haskey(vars, t.text) || throw(ArgumentError("unknown variable '$(t.text)'"))
        return vars[t.text]
    elseif t.kind == :op && t.text == "("
        val = parse_sum(p, vars, makeconst)
        ct = take_token(p)
        (ct.kind == :op && ct.text == ")") || throw(ArgumentError("expected ')'"))
        return val
    end
    throw(ArgumentError("unexpected token '$(t.text)'"))
end

function parse_expression(expr::AbstractString, vars::AbstractDict{String,V}, makeconst) where {V}
    toks = tokenize(expr)
    isempty(toks) && throw(ArgumentError("empty expression"))
    p = Parser(toks, 1)
    val = parse_sum(p, vars, makeconst)
    if p.pos <= length(p.tokens)
        throw(ArgumentError("unexpected token '$(p.tokens[p.pos].text)'"))
    end
    return val
end

function stackup(expr::AbstractString, vars::Dict{String,Interval})
    v = parse_expression(expr, vars, x -> Interval(x, x))
    return (nominal = nominal(v), min = v.lo, max = v.hi, halfwidth = halfwidth(v))
end

function stackup_rss(expr::AbstractString, vars::Dict{String,Interval}, z::Float64 = 3.0)
    (!isfinite(z) || z <= 0.0) && throw(ArgumentError("sigma multiplier z must be finite and positive"))
    duals = Dict{String,Dual}()
    for (k, v) in vars
        duals[k] = Dual(nominal(v), Dict{String,Float64}(k => 1.0))
    end
    d = parse_expression(expr, duals, x -> Dual(x, Dict{String,Float64}()))
    contributions = NamedTuple{(:name, :sensitivity, :halfwidth, :contribution), Tuple{String,Float64,Float64,Float64}}[]
    sum_sq = 0.0
    worst = 0.0
    for k in sort!(collect(keys(vars)))
        s = get(d.grad, k, 0.0)
        w = halfwidth(vars[k])
        c = s * w
        push!(contributions, (name = k, sensitivity = s, halfwidth = w, contribution = c))
        sum_sq += c^2
        worst += abs(c)
    end
    rss = z * sqrt(sum_sq)
    return (nominal = d.val, worst_min = d.val - worst, worst_max = d.val + worst,
            rss_halfwidth = rss, rss_min = d.val - rss, rss_max = d.val + rss,
            contributions = contributions)
end

end
