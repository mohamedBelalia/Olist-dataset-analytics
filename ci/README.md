# CI data sample

`sample_data/` holds a small extract (889 orders) of the
[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce),
published by Olist on Kaggle under
[CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/).
The extract is shared under the same license (non-commercial use, attribution, share-alike).

**Changes made:** only a subset of the rows is kept; the values are unchanged.
The selection is done by [scripts/create_ci_sample.py](../scripts/create_ci_sample.py).

It is only meant to test the pipeline. **Do not compute KPIs from it**: rare cases are
over-represented on purpose.
