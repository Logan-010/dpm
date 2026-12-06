module Args (parse) where

import Data.Args (newParser)
import Data.Args qualified as AG
import Data.Functor ((<&>))

data Cli = Cli {} deriving (Show, Eq)

parse :: [String] -> Either String Cli
parse s = AG.parse parser s <&> decodeResult
  where
    parser = newParser [] Nothing

    decodeResult _ = Cli
