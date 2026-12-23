{-# LANGUAGE ForeignFunctionInterface, CApiFFI #-}
module Ffi where
import Foreign
import Foreign.C
foreign import ccall "wrapper" mkCmp :: (Ptr CInt -> Ptr CInt -> IO CInt) -> IO (FunPtr (Ptr CInt -> Ptr CInt -> IO CInt))
foreign import ccall "stdlib.h qsort" c_qsort :: Ptr CInt -> CSize -> CSize -> FunPtr (Ptr CInt -> Ptr CInt -> IO CInt) -> IO ()
foreign import capi "math.h sin" c_sin :: Double -> Double
foreign import ccall "dynamic" callD :: FunPtr (Double -> Double) -> Double -> Double
foreign import ccall "&cos" p_cos :: FunPtr (Double -> Double)
foreign import ccall "call_back" callBack :: CInt -> IO CInt
foreign export ccall hsTwice :: CInt -> IO CInt
hsTwice :: CInt -> IO CInt
hsTwice n = pure (n * 2)
sortC :: [Int] -> IO [Int]
sortC xs = withArrayLen (map fromIntegral xs) $ \n p -> do
  f <- mkCmp (\a b -> do x <- peek a; y <- peek b; pure (fromIntegral (fromEnum (compare x y) - 1)))
  c_qsort p (fromIntegral n) 4 f
  freeHaskellFunPtr f
  map fromIntegral <$> peekArray n p
unusedFfi :: Double -> Double
unusedFfi x = c_sin x + callD p_cos x + 12345.678
{-# NOINLINE unusedFfi #-}
