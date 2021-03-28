module ToleranceStack

export Interval, symmetric, nominal, halfwidth, span, parse_expression, stackup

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

function parse_sum(p::Parser, vars::Dict{String,Interval})
    val = parse_product(p, vars)
    while true
        t = peek_token(p)
        t === nothing && break
        if t.kind == :op && (t.text == "+" || t.text == "-")
            take_token(p)
            rhs = parse_product(p, vars)
            val = t.text == "+" ? val + rhs : val - rhs
        else
            break
        end
    end
    return val
end

function parse_product(p::Parser, vars::Dict{String,Interval})
    val = parse_unary(p, vars)
    while true
        t = peek_token(p)
        t === nothing && break
        if t.kind == :op && (t.text == "*" || t.text == "/")
            take_token(p)
            rhs = parse_unary(p, vars)
            val = t.text == "*" ? val * rhs : val / rhs
        else
            break
        end
    end
    return val
end

function parse_unary(p::Parser, vars::Dict{String,Interval})
    t = peek_token(p)
    t === nothing && throw(ArgumentError("unexpected end of expression"))
    if t.kind == :op && t.text == "-"
        take_token(p)
        return -parse_unary(p, vars)
    elseif t.kind == :op && t.text == "+"
        take_token(p)
        return parse_unary(p, vars)
    end
    return parse_power(p, vars)
end

function parse_power(p::Parser, vars::Dict{String,Interval})
    base = parse_primary(p, vars)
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

function parse_primary(p::Parser, vars::Dict{String,Interval})
    t = take_token(p)
    if t.kind == :num
        v = tryparse(Float64, t.text)
        v === nothing && throw(ArgumentError("invalid number '$(t.text)'"))
        isfinite(v) || throw(ArgumentError("number out of range '$(t.text)'"))
        return Interval(v, v)
    elseif t.kind == :id
        nt = peek_token(p)
        if nt !== nothing && nt.kind == :op && nt.text == "("
            take_token(p)
            arg = parse_sum(p, vars)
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
        val = parse_sum(p, vars)
        ct = take_token(p)
        (ct.kind == :op && ct.text == ")") || throw(ArgumentError("expected ')'"))
        return val
    end
    throw(ArgumentError("unexpected token '$(t.text)'"))
end

function parse_expression(expr::AbstractString, vars::Dict{String,Interval})
    toks = tokenize(expr)
    isempty(toks) && throw(ArgumentError("empty expression"))
    p = Parser(toks, 1)
    val = parse_sum(p, vars)
    if p.pos <= length(p.tokens)
        throw(ArgumentError("unexpected token '$(p.tokens[p.pos].text)'"))
    end
    return val
end

function stackup(expr::AbstractString, vars::Dict{String,Interval})
    v = parse_expression(expr, vars)
    return (nominal = nominal(v), min = v.lo, max = v.hi, halfwidth = halfwidth(v))
end

end
