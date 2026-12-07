{-# LANGUAGE CPP #-}

module Install.Admin (isAdmin) where

#ifdef mingw32_HOST_OS

{-# LANGUAGE ForeignFunctionInterface #-}

import Foreign.C.Types (CInt(..))

foreign import stdcall unsafe "IsUserAnAdmin"
    c_IsUserAnAdmin :: IO CInt

isAdmin :: IO Bool
isAdmin = (/= 0) <$> c_IsUserAnAdmin

#else

import System.Posix.User (getEffectiveUserID)

isAdmin :: IO Bool
isAdmin = (== 0) <$> getEffectiveUserID

#endif
