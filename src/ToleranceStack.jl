module ToleranceStack

export Interval, symmetric, nominal, halfwidth, span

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

Base.:+(a::Interval, c::Real) = a + Interval(Float64(c), Float64(c))
Base.:+(c::Real, a::Interval) = Interval(Float64(c), Float64(c)) + a
Base.:-(a::Interval, c::Real) = a - Interval(Float64(c), Float64(c))
Base.:-(c::Real, a::Interval) = Interval(Float64(c), Float64(c)) - a
Base.:*(a::Interval, c::Real) = a * Interval(Float64(c), Float64(c))
Base.:*(c::Real, a::Interval) = Interval(Float64(c), Float64(c)) * a
Base.:/(a::Interval, c::Real) = a / Interval(Float64(c), Float64(c))
Base.:/(c::Real, a::Interval) = Interval(Float64(c), Float64(c)) / a

end
