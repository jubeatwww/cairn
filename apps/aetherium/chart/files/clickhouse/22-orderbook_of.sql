-- orderbook_of(symbol = '2330.TW'): orderbook (18-orderbook.sql) for one stock, for a reader that
-- wants one stock's books over a time range (hindsight). orderbook appends '.TW' to market_quotes'
-- symbols, and ClickHouse can't take a WHERE on that back to market_quotes' primary key: a query of
-- orderbook for one stock reads every stock's books in its time range. Here the symbol is a
-- parameter, its last three characters ('.TW') taken off before it reaches market_quotes (a left()
-- of a constant, which ClickHouse folds into the primary key condition), and the outer WHERE reads
-- the renamed one, so the rows are exactly orderbook's for the stock. The rest is orderbook's: keep
-- the two the same.
CREATE OR REPLACE VIEW orderbook_of AS
SELECT
    ts, symbol,
    bid1, bid2, bid3, bid4, bid5, bid1_vol, bid2_vol, bid3_vol, bid4_vol, bid5_vol,
    ask1, ask2, ask3, ask4, ask5, ask1_vol, ask2_vol, ask3_vol, ask4_vol, ask5_vol
FROM orderbook_mdj
WHERE symbol = {symbol:String}
UNION ALL
SELECT
    CAST(ts AS DateTime64(3)) AS ts,
    concat(symbol, '.TW') AS symbol,
    toUInt32(round(bid1 * 100)) AS bid1, toUInt32(round(bid2 * 100)) AS bid2,
    toUInt32(round(bid3 * 100)) AS bid3, toUInt32(round(bid4 * 100)) AS bid4,
    toUInt32(round(bid5 * 100)) AS bid5,
    intDiv(bid1_qty, 1000) AS bid1_vol, intDiv(bid2_qty, 1000) AS bid2_vol,
    intDiv(bid3_qty, 1000) AS bid3_vol, intDiv(bid4_qty, 1000) AS bid4_vol,
    intDiv(bid5_qty, 1000) AS bid5_vol,
    toUInt32(round(ask1 * 100)) AS ask1, toUInt32(round(ask2 * 100)) AS ask2,
    toUInt32(round(ask3 * 100)) AS ask3, toUInt32(round(ask4 * 100)) AS ask4,
    toUInt32(round(ask5 * 100)) AS ask5,
    intDiv(ask1_qty, 1000) AS ask1_vol, intDiv(ask2_qty, 1000) AS ask2_vol,
    intDiv(ask3_qty, 1000) AS ask3_vol, intDiv(ask4_qty, 1000) AS ask4_vol,
    intDiv(ask5_qty, 1000) AS ask5_vol
FROM
(
    SELECT *
    FROM market_quotes
    WHERE symbol = left({symbol:String}, -3) AND asset = 'stock' AND source = 'moneydj'
)
WHERE symbol = {symbol:String}
