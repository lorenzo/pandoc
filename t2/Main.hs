{-# LANGUAGE OverloadedStrings #-}
module Main where
import Data.Aeson
import qualified Data.ByteString.Lazy.Char8 as L
import qualified Data.Map.Strict as M
import qualified Data.Text as T
import qualified Data.Text.IO as T
import qualified Data.Vector as V
import Data.Time
main :: IO ()
main = do
  let v = toJSON (M.fromList [(T.pack (show i), V.fromList [i .. i + 20]) | i <- [1 .. 20000 :: Int]])
      s = encode v
  print (L.length s)
  print (decode s == Just v)
  print (eitherDecode "{\"a\": [1, 2, }" :: Either String Value)
  T.putStrLn (T.toUpper (T.intercalate ", " (map (T.pack . show) (take 10 (M.toList (M.fromList (zip [1 :: Int ..] ("abcdefghijkl" :: String))))))))
  print (diffDays (fromGregorian 2024 3 1) (fromGregorian 2023 1 1))
