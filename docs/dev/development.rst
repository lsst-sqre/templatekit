#################
Development guide
#################

This page describes how to develop Templatekit, the Python package.
For information on developing templates *in* a template repository, see the :doc:`../template-guide/index`.

Scope of contributions
======================

Templatekit is an open source package, meaning that you can contribute to Templatekit itself, or fork Templatekit for your own purposes.

Since Templatekit is intended for internal use by Rubin Observatory, community contributions can only be accepted if they align with Rubin Observatory's aims.
For that reason, it's a good idea to propose changes with a new `GitHub issue`_ before investing time in making a pull request.

Templatekit is developed by the LSST SQuaRE team.

.. _GitHub issue: https://github.com/lsst-sqre/templatekit/issues/new

.. _dev-environment:

Setting up a local development environment
==========================================

Templatekit is developed with uv, which provides the Python interpreter, the virtual environment and the dependencies.
Install uv, then clone or fork the repository and initialize it:

.. code-block:: bash

   git clone --recurse-submodules https://github.com/lsst-sqre/templatekit
   cd templatekit
   make init

These commands do three things:

1. Clone Templatekit with its test data (`lsst/templates`_).
2. Create a virtual environment in :file:`.venv` (``uv sync``) that contains Templatekit in editable mode and the development dependencies, including tox and the documentation dependencies, at the versions pinned in :file:`uv.lock`.
3. Install the pre-commit hooks.

Templatekit itself supports Python 3.10 and later, but the documentation dependencies need Python 3.12 or later.
If ``make init`` reports that the interpreter is too old, select a newer one for this checkout with ``uv python pin 3.12`` and run ``make init`` again.

Run commands in the environment with ``uv run``, for example ``uv run templatekit --help``.

.. _pre-commit-hooks:

Pre-commit hooks
================

The pre-commit hooks, which are automatically installed by running the :command:`make init` command on :ref:`set up <dev-environment>`, ensure that files are valid and properly formatted.
Some pre-commit hooks automatically reformat code:

``isort``
    Automatically sorts imports in Python modules.

``black``
    Automatically formats Python code.

``blacken-docs``
    Automatically formats Python code in reStructuredText documentation and docstrings.

When these hooks fail, your Git commit will be aborted.
To proceed, stage the new modifications and proceed with your Git commit.

.. _dev-dependencies:

Dependencies and the lock file
==============================

The development dependencies are declared as dependency groups in :file:`pyproject.toml`.
:file:`uv.lock` pins the version and the hashes of every package in those groups, and of Templatekit's own dependencies, so that a local environment and the GitHub Actions workflows install the same packages.
The pins apply to development only: people who install Templatekit from PyPI get the dependencies that their own installer resolves.

.. list-table:: Dependency groups
   :widths: 20 80
   :header-rows: 1

   * - Group
     - Contents
   * - ``test``
     - pytest and its plugins. Includes the ``coverage`` group.
   * - ``coverage``
     - coverage, for the ``coverage-report`` tox environment.
   * - ``typing``
     - mypy and type stubs. Includes the ``test`` group, since mypy also checks the tests.
   * - ``lint``
     - pre-commit and ruff, and uv itself: the uv version pinned here is the one that the GitHub Actions workflows install.
   * - ``docs``
     - The Sphinx dependencies (Documenteer). This group needs Python 3.12 or later.
   * - ``tox``
     - tox and its tox-uv plugin.
   * - ``build``
     - The tools that build the package for PyPI (see :ref:`dev-packaging`).
   * - ``packaging``
     - The tools that check the built package (see :ref:`dev-packaging`).
   * - ``dev``
     - The ``test`` and ``typing`` groups. uv installs this group by default.

After you change a dependency in :file:`pyproject.toml`, run ``uv lock`` to update :file:`uv.lock`, and commit both files.
The workflows install with ``--locked``, so they fail if :file:`uv.lock` doesn't match :file:`pyproject.toml`.

To update the pinned versions:

.. code-block:: sh

   make update-deps

This command runs ``uv lock --upgrade``, which moves every pin to the newest release that the requirements allow, and updates the pre-commit hooks.
``make update`` does the same and then updates the local environment.
Dependabot also proposes updates of :file:`uv.lock` each month, and only proposes a release once it is seven days old.
That update covers the dependencies named in :file:`pyproject.toml`, which include the build tools, the package check tools and uv.
A package that is only in :file:`uv.lock` moves with ``make update-deps`` or with a Dependabot security update, which does not wait seven days.

The ``Python CI`` workflow tests with the pinned versions.
The ``Periodic CI`` workflow runs the same tests each week after updating the lock, in the job only, to the newest release of every dependency, which gives early notice when a new release of a dependency breaks Templatekit.

.. _dev-run-tests:

Running tests
=============

To test the library, run tox_, which tests the library the same way that the CI workflow does:

.. code-block:: sh

   uv run --only-group=tox tox run

tox and its tox-uv plugin come from the ``tox`` dependency group, so this runs the version of tox that :file:`uv.lock` pins.
tox installs each of its environments from :file:`uv.lock` as well (see the ``dependency_groups`` settings in :file:`tox.ini`).

To see a listing of test environments, run:

.. code-block:: sh

   uv run --only-group=tox tox list

To run a specific test or list of tests, you can add test file names (and any other pytest_ options) after ``--`` when executing the ``py`` tox environment.
For example:

.. code-block:: sh

   uv run --only-group=tox tox run -e py -- tests/test_repo.py

The ``py`` environment uses the Python interpreter of the development environment.
To test with another supported version, name it in the environment, for example ``py310`` or ``py311``; uv downloads the interpreter if necessary:

.. code-block:: sh

   uv run --only-group=tox tox run -e py310

Occasionally you may need to update the ``tests/data/templates`` submodule:

.. code-block:: bash

   git submodule update --recursive

.. _dev-build-docs:

Building documentation
======================

Documentation is built with Sphinx_:

.. _Sphinx: https://www.sphinx-doc.org/en/master/

.. code-block:: sh

   uv run --only-group=tox tox run -e docs

The build documentation is located in the :file:`docs/_build/html` directory.
The ``docs`` environment needs Python 3.12 or later.

.. _dev-packaging:

Building and checking the package
=================================

To build the sdist and wheel in the same way that the release workflow does, and to check them, run:

.. code-block:: sh

   uv run --only-group=tox tox run -e packaging

This environment runs the steps of the ``Build distribution`` job that builds a release (:file:`.github/workflows/publish.yaml`), and of the ``Test packaging`` job that runs for every pull request:

1. It writes the build tools that :file:`uv.lock` pins to a constraints file.
2. It builds the package with ``uv build``, which accepts only those pinned build tools and verifies their hashes.
   The build fails if it needs a build tool that isn't pinned.
   The files in the wheel are dated by the last commit, so building a commit twice gives the same wheel, and the SHA-256 of a local wheel can be compared with the checksum that the GitHub Actions job prints for the same commit.
3. It checks the wheel with check-wheel-contents and the metadata and README of both files with ``twine check --strict``.

The build tools are pinned through the ``build`` dependency group in :file:`pyproject.toml`.
That group must list the same requirements as ``requires`` in the ``[build-system]`` table: if you change one, change the other, and run ``uv lock``.
The check tools are in the ``packaging`` dependency group.
The pins of both groups are updated with the rest of :file:`uv.lock` (see :ref:`dev-dependencies`).

The ``Periodic CI`` workflow builds the package each week with the newest releases of the build tools instead of the pinned ones, which gives early notice when a new release of a build tool breaks the build.

.. _dev-change-log:

Updating the change log
=======================

Each pull request should update the change log (:file:`CHANGELOG.rst`).
Add a description of new features and fixes as list items under a section at the top of the change log called "Unreleased:"

.. code-block:: rst

   Unreleased
   ----------

   - Description of the feature or fix.

If the next version is known (because Templatekit's master branch is being prepared for a new major or minor version), the section may contain that version information:

.. code-block:: rst

   X.Y.0 (unreleased)
   ------------------

   - Description of the feature or fix.

If the exact version and release date is known (:doc:`because a release is being prepared <release>`), the section header is formatted as:

.. code-block:: rst

   X.Y.0 (YYYY-MM-DD)
   ------------------

   - Description of the feature or fix.

.. _style-guide:

Style guide
===========

Code
----

- The code style follows :pep:`8`, though in practice lean on Black and isort to format the code for you.

- Use :pep:`484` type annotations.
  The ``typing`` tox environment, which runs mypy_, ensures that the project's types are consistent.

- Write tests for Pytest_.

Documentation
-------------

- Follow the `LSST DM User Documentation Style Guide`_, which is primarily based on the `Google Developer Style Guide`_.

- Document the Python API with numpydoc-formatted docstrings.
  See the `LSST DM Docstring Style Guide`_.

- Follow the `LSST DM ReStructuredTextStyle Guide`_.
  In particular, ensure that prose is written **one-sentence-per-line** for better Git diffs.

.. _`LSST DM User Documentation Style Guide`: https://developer.lsst.io/user-docs/index.html
.. _`Google Developer Style Guide`: https://developers.google.com/style/
.. _`LSST DM Docstring Style Guide`: https://developer.lsst.io/python/style.html
.. _`LSST DM ReStructuredTextStyle Guide`: https://developer.lsst.io/restructuredtext/style.html
