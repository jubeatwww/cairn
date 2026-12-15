-- tick_futures_of(symbol = 'FITXN*1.TF'): tick_futures (16-tick_futures.sql) for one symbol, for a
-- reader that wants one symbol's trades over a time range (hindsight). tick_futures renames
-- Shioaji's symbols, and ClickHouse can't take a WHERE on the renamed symbol back to market_trades'
-- primary key: a query of tick_futures for one symbol reads every futures symbol's trades in its
-- time range. Here the symbol is a parameter, mapped back to Shioaji's name before it reaches
-- market_trades, so a query reads only that symbol's trades. multiIf, not transform: ClickHouse
-- folds a multiIf of constants into the primary key condition, a transform it doesn't. The outer
-- WHERE reads the renamed symbol (the alias), so the rows are exactly tick_futures' for the symbol.
-- The rest is tick_futures': keep the two the same.
CREATE OR REPLACE VIEW tick_futures_of AS
SELECT CAST(ts AS DateTime64(3)) AS ts, symbol, trade_date, price, bid, ask, volume, total_volume,
       direction, mark_bias, buy_match_qty, sell_match_qty, seq
FROM tick_futures_mdj
WHERE symbol = {symbol:String} AND ts < toDateTime('2026-10-21 22:00:00', 'UTC')
UNION ALL
SELECT
    CAST(ts AS DateTime64(3)) AS ts,
    transform(symbol, ['TXF', 'MXF', 'TMF'], ['FITXN*1.TF', 'FIMTXN*1.TF', 'FITMN*1.TF'], symbol) AS symbol,
    toUInt32(toYYYYMMDD(toDate(ts + INTERVAL 8 HOUR - INTERVAL 6 HOUR))) AS trade_date,
    toUInt32(round(price * 100)) AS price,
    toUInt32(round(bid * 100)) AS bid,
    toUInt32(round(ask * 100)) AS ask,
    qty AS volume,
    toUInt32(extra['total_volume']) AS total_volume,
    toUInt8(transform(side, [1, 2], [2, 1], 0)) AS direction,
    toInt32(0) AS mark_bias,
    toUInt32(0) AS buy_match_qty,
    toUInt32(0) AS sell_match_qty,
    toUInt32(seq) AS seq
FROM
(
    SELECT *
    FROM market_trades
    WHERE symbol = multiIf({symbol:String} = 'FITXN*1.TF', 'TXF', {symbol:String} = 'FIMTXN*1.TF', 'MXF',
                           {symbol:String} = 'FITMN*1.TF', 'TMF', {symbol:String})
      AND asset = 'futures' AND source = 'sinopac'
      AND ts >= toDateTime64('2026-10-21 22:00:00', 6, 'UTC')
      AND (origin = 'hist'
           OR (origin = 'stream' AND trial = 0
               AND (symbol, contract, toDate(ts + INTERVAL 2 HOUR), session) NOT IN
                   (SELECT symbol, contract, day, session FROM futures_hist_units)))
)
WHERE symbol = {symbol:String}
