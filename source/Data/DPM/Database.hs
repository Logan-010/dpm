{-# LANGUAGE LambdaCase #-}

module Data.DPM.Database (Index, load, search) where

import Control.Monad (forM)
import Crypto.DPM (decodeHex)
import Data.DPM.Archive (readManifest)
import Data.DPM.Manifest
  ( Hash,
    Manifest (description, name),
    newHash,
  )
import Data.List (sortOn)
import Data.Map (Map)
import Data.Map qualified as M
import GHC.Arr (array, listArray, (!))
import System.Directory (listDirectory)
import System.FilePath ((</>))

type Index = Map Hash Manifest

eitherToMaybe :: Either a b -> Maybe b
eitherToMaybe = either (const Nothing) Just

load :: FilePath -> IO Index
load path = do
  entries <- listDirectory path
  values <- forM entries $ \entry -> case decodeHex entry >>= eitherToMaybe . newHash of
    Just bs ->
      readManifest (path </> entry) >>= \case
        Just ma -> pure (bs, ma)
        Nothing -> fail "Missing manifest"
    Nothing -> fail "Invalid hash hex"

  pure $ M.fromList values

levenshteinDistance :: String -> String -> Int
levenshteinDistance s t = d ! (m, n)
  where
    m = length s
    n = length t

    s' = listArray (1, m) s
    t' = listArray (1, n) t

    d =
      array
        ((0, 0), (m, n))
        [((i, j), dist i j) | i <- [0 .. m], j <- [0 .. n]]

    dist i 0 = i
    dist 0 j = j
    dist i j =
      minimum
        [ d ! (i - 1, j) + 1,
          d ! (i, j - 1) + 1,
          d ! (i - 1, j - 1) + substitutionCost
        ]
      where
        substitutionCost =
          if s' ! i == t' ! j then 0 else 1

search :: String -> Index -> [(Hash, Manifest)]
search term =
  map fst
    . sortOn snd
    . filter ((<= 5) . snd)
    . map (\entry -> (entry, distance $ snd entry))
    . M.toList
  where
    fzs = levenshteinDistance term

    distance :: Manifest -> Double
    distance manifest =
      let d1 = fromIntegral $ fzs $ name manifest
          d2 = fromIntegral $ fzs $ description manifest
       in d1 * (2 / 3) + d2 * (1 / 3)
