{-# LANGUAGE BangPatterns #-}
module Lib where
import qualified Data.Map.Strict as M
import Data.IORef
import Data.List (foldl')
import System.IO.Unsafe
import Control.Exception

-- used
primes :: [Int]
primes = sieve [2 ..] where sieve (p:xs) = p : sieve [x | x <- xs, x `mod` p /= 0]
                            sieve [] = []
{-# NOINLINE primes #-}

counter :: IORef Int
counter = unsafePerformIO (newIORef 0)
{-# NOINLINE counter #-}

table :: M.Map Int String
table = M.fromList [(i, show (i * i)) | i <- [1 .. 2000]]
{-# NOINLINE table #-}

usedLookup :: Int -> String
usedLookup i = M.findWithDefault "USED_MISSING_STRING" i table
{-# NOINLINE usedLookup #-}

data Op = A Int | B Int Int | C | D String | E' Double | F' | G Op Op | H [Op] | I' Integer | J' | K
  deriving (Show, Eq, Ord)

-- jump table on constructors and on ints
eval :: Op -> Int
eval o = case o of
  A n -> n
  B a b -> a * b + eval (A a)
  C -> 17
  D s -> length s
  E' d -> truncate (d * 2.5)
  F' -> dispatch 3 4
  G a b -> eval a - eval b
  H os -> foldl' (\acc x -> acc + eval x) 0 os
  I' n -> fromInteger (n `mod` 1000003)
  J' -> dispatch 9 1
  K -> 0
{-# NOINLINE eval #-}

dispatch :: Int -> Int -> Int
dispatch n x = case n of
  0 -> x + 1
  1 -> x * 3
  2 -> x - 7
  3 -> x * x
  4 -> x `div` 2
  5 -> x `mod` 13
  6 -> negate x
  7 -> dispatch (x `mod` 7) (x + 5)
  8 -> x + 100
  9 -> x * 1000
  10 -> x - 1000
  _ -> if x > 50 then x else dispatch (n - 11) x
{-# NOINLINE dispatch #-}

data MyErr = MyErr Int deriving Show
instance Exception MyErr

risky :: Int -> IO Int
risky n | n `mod` 3 == 0 = throwIO (MyErr n)
        | n `mod` 5 == 0 = evaluate (n `div` 0)
        | otherwise = modifyIORef' counter (+ n) >> readIORef counter
{-# NOINLINE risky #-}

-- unused
unusedBig :: Int -> String
unusedBig n = concatMap (\k -> "UNUSED_MARKER_STRING" ++ show (k * n) ++ usedLookup k) [1 .. n]
{-# NOINLINE unusedBig #-}

unusedDispatch :: Int -> Int -> Int
unusedDispatch n x = case n of
  0 -> x + 11
  1 -> x * 31
  2 -> x - 71
  3 -> x * x + 9
  4 -> x `div` 21
  5 -> x `mod` 131
  6 -> negate x
  _ -> unusedDispatch (n - 3) (length (unusedBig x))
{-# NOINLINE unusedDispatch #-}

unusedCaf :: M.Map String [Int]
unusedCaf = M.fromList [(unusedBig i, [i .. i * 3]) | i <- [1 .. 100]]
{-# NOINLINE unusedCaf #-}

unusedIO :: IO ()
unusedIO = do
  r <- try (risky 3) :: IO (Either MyErr Int)
  print r
  mapM_ print (M.toList unusedCaf)
{-# NOINLINE unusedIO #-}
