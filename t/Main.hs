module Main where
import Lib
import Ffi
import Control.Concurrent
import Control.Concurrent.STM
import Control.Exception
import Control.Monad
import qualified Data.Map.Strict as M
import System.Mem
import System.Timeout
import Text.Read (readMaybe)

main :: IO ()
main = do
  print (primes !! 600)
  putStrLn (usedLookup 44 ++ usedLookup 99999)
  print (map eval [A 3, B 4 5, C, D "xyz", E' 3.5, F', G (A 1) K, H [A 1, C, J'], I' (2 ^ 200), J', K])
  print [dispatch n x | n <- [0 .. 14], x <- [1, 60]]
  print (maximum [H [A 1], G C K, D "q"])
  rs <- forM [1 .. 300] $ \n -> do
    r <- try (risky n)
    case r of
      Right v -> pure v
      Left e | Just (MyErr k) <- fromException e -> pure (negate k)
             | Just DivideByZero <- fromException e -> pure (-1)
             | otherwise -> throwIO e
  print (sum rs)
  r <- try (evaluate (head (filter (> 10) [1 .. 5 :: Int]))) :: IO (Either SomeException Int)
  putStrLn (either (const "empty") show r)
  so <- try (evaluate (foldr (+) 0 [1 .. 3000000 :: Integer])) :: IO (Either AsyncException Integer)
  print so
  -- GC heavy
  let go :: Int -> M.Map Int [Int] -> M.Map Int [Int]
      go 0 m = m
      go n m = go (n - 1) (M.insertWith (\a b -> take 20 (a ++ b)) (n * 7919 `mod` 5003) [n, n + 1] m)
      m = go 400000 M.empty
  print (M.size m, sum (map sum (M.elems m)))
  performMajorGC
  print (sum (take 700 primes), M.size table)
  -- threads, STM, async exceptions
  tv <- newTVarIO (0 :: Int)
  ms <- forM [1 .. 200] $ \i -> do
    mv <- newEmptyMVar
    _ <- forkFinally (forM_ [1 .. 100] $ \_ -> atomically (modifyTVar' tv (+ i))) (\_ -> putMVar mv ())
    pure mv
  mapM_ takeMVar ms
  readTVarIO tv >>= print
  t <- timeout 200000 (evaluate (length (cycle [1 :: Int])) `finally` putStrLn "cleanup")
  print t
  bl <- try (newEmptyMVar >>= takeMVar) :: IO (Either BlockedIndefinitelyOnMVar ())
  print bl
  sortC [5, 3, 99, -4, 7, 0, 23] >>= print
  callBack 20 >>= print
  print (readMaybe "[(1,\"a\"),(2,\"b\")]" :: Maybe [(Int, String)])
  print (fromIntegral (eval (A 7)) * 1.25 + sqrt 2 :: Double)
