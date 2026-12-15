-- tick_data_of(symbol = '2330.TW'): tick_data (19-tick_data.sql) for one stock, for a reader that
-- wants one stock's trades over a time range (hindsight). As orderbook_of (22-orderbook_of.sql) is
-- to orderbook: the symbol is a parameter, its last three characters taken off before it reaches
-- market_trades' primary key, and the outer WHERE reads the renamed one. The rest is tick_data's:
-- keep the two the same.
CREATE OR REPLACE VIEW tick_data_of AS
SELECT CAST(ts AS DateTime64(3)) AS ts, symbol, price, bid, ask, volume, direction, seq
FROM tick_data_mdj
WHERE symbol = {symbol:String}
UNION ALL
SELECT
    CAST(ts AS DateTime64(3)) AS ts,
    concat(symbol, '.TW') AS symbol,
    toUInt32(round(price * 100)) AS price,
    toUInt32(round(bid * 100)) AS bid,
    toUInt32(round(ask * 100)) AS ask,
    intDiv(qty, 1000) AS volume,
    toUInt8(transform(side, [1, 2], [2, 1], 0)) AS direction,
    toUInt32(seq) AS seq
FROM
(
    SELECT *
    FROM market_trades
    WHERE symbol = left({symbol:String}, -3)
      AND asset = 'stock' AND origin = 'hist' AND session = 'regular'
      AND (source = 'moneydj' AND trade_date < '2026-10-28'
          OR source = 'sinopac' AND trade_date >= '2026-10-28')
)
WHERE symbol = {symbol:String}
